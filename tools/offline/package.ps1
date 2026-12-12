# Build on a connected Windows x64 PC with JDK 17. Run from any directory.
param([string]$Output = (Join-Path $PSScriptRoot '../../build/student-sandbox.zip'))
$ErrorActionPreference = 'Stop'
$Output = [IO.Path]::GetFullPath($Output)
$root = (Resolve-Path "$PSScriptRoot/../..").Path
$work = Join-Path ([IO.Path]::GetTempPath()) ("frc-" + [guid]::NewGuid().ToString('N').Substring(0,8))
$bundle = "$work/bundle"
$project = "$work/source"
$previousHome = $env:GRADLE_USER_HOME
$previousJava = $env:JAVA_HOME

function Invoke-Checked($program, [string[]]$arguments) {
    & $program @arguments
    if ($LASTEXITCODE -ne 0) { throw "$program failed with exit code $LASTEXITCODE" }
}

try {
    New-Item -ItemType Directory -Path $project | Out-Null
    foreach ($item in 'src','gradle','vendordeps','.wpilib','.vscode','.gitignore','settings.gradle','build.gradle','gradlew','gradlew.bat','WPILib-License.md','AdvantageKit-License.md') {
        Copy-Item -LiteralPath "$root/$item" -Destination $project -Recurse
    }
    New-Item -ItemType Directory -Path $bundle | Out-Null
    Copy-Item "$PSScriptRoot/Open Sandbox.cmd" $bundle
    # Make an independent checkout for the offline test before the build generates files.
    Invoke-Checked git @('-C',$project,'init','--quiet')
    Invoke-Checked git @('-C',$project,'add','.')
    Invoke-Checked git @('-C',$project,'-c','user.name=Packaging','-c','user.email=packaging@localhost','-c','commit.gpgsign=false','commit','--quiet','-m','Offline verification fixture')
    $checkout = "$work/student clone"
    Invoke-Checked git @('clone','--quiet','--no-local',$project,$checkout)
    if (Test-Path "$env:PUBLIC/wpilib/2026/jdk/bin/java.exe") {
        $env:JAVA_HOME = "$env:PUBLIC/wpilib/2026/jdk"
    }
    $env:GRADLE_USER_HOME = "$work/gradle"
    # Resolve simulation and test classpaths even when the template has no tests.
    $resolveScript = "$work/resolve.gradle"
    $remoteRepos = @'
// Keep a mentor's local Maven installs from masking missing archive entries.
settingsEvaluated { s ->
    s.pluginManagement.repositories.removeAll { it.hasProperty('url') && it.url.scheme == 'file' }
}
projectsEvaluated {
    allprojects {
        repositories.removeAll { it.hasProperty('url') && it.url.scheme == 'file' }
    }
}
'@
    @'
allprojects {
    tasks.register('prepareStudentSandbox') {
        doLast {
            ['testRuntimeClasspath', 'annotationProcessor', 'nativeRelease',
             'simulationRelease', 'roborioRelease'].each {
                configurations.getByName(it).resolve()
            }
        }
    }
}
'@ | Set-Content $resolveScript -Encoding Ascii
    Add-Content $resolveScript $remoteRepos -Encoding Ascii
    $tasks = @('--no-daemon','-x','spotlessApply','-x','spotlessCheck','-I',$resolveScript,'build','prepareStudentSandbox')
    Push-Location $project
    try { Invoke-Checked '.\gradlew.bat' $tasks } finally { Pop-Location }

    $cache = "$bundle/gradle-home"
    New-Item -ItemType Directory -Path "$cache/caches" -Force | Out-Null
    Copy-Item "$env:GRADLE_USER_HOME/caches/modules-2" "$cache/caches" -Recurse
    Copy-Item "$env:GRADLE_USER_HOME/permwrapper" $cache -Recurse
    Get-ChildItem $cache -File -Recurse -Include '*.lock','*.lck','gc.properties' | Remove-Item
    @'
gradle.startParameter.offline = true
gradle.startParameter.excludedTaskNames += ['spotlessApply', 'spotlessCheck']
beforeSettings { settings -> settings.caches.cleanup = org.gradle.api.cache.Cleanup.DISABLED }
'@ | Set-Content "$cache/init.gradle" -Encoding Ascii
    $zip = Join-Path $work 'student-sandbox.zip'
    # Explorer treats tar's synthetic "./" root as an empty compressed folder.
    Invoke-Checked tar.exe @('-a','-cf',$zip,'-C',$bundle,'Open Sandbox.cmd','gradle-home')
    $verify = "$work/verify"
    $shell = New-Object -ComObject Shell.Application
    $folder = $shell.NameSpace([string]$zip)
    if (!$folder -or !$folder.ParseName('Open Sandbox.cmd') -or !$folder.ParseName('gradle-home')) {
        throw 'Windows Explorer cannot see the launcher and Gradle cache in the ZIP.'
    }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [IO.Compression.ZipFile]::ExtractToDirectory($zip, $verify)
    $env:GRADLE_USER_HOME = "$verify/gradle-home"
    Push-Location $checkout
    try {
        Invoke-Checked '.\gradlew.bat' @('--offline','--no-daemon','-I',$resolveScript,'build','prepareStudentSandbox')
    } finally { Pop-Location }
    New-Item -ItemType Directory -Path ([IO.Path]::GetDirectoryName($Output)) -Force | Out-Null
    Copy-Item $zip $Output -Force
    Write-Host "Verified $Output"
} finally {
    $env:GRADLE_USER_HOME = $previousHome
    $env:JAVA_HOME = $previousJava
    if (Test-Path -LiteralPath $work) {
        $actual = (Resolve-Path -LiteralPath $work).Path
        if ((Split-Path $actual -Parent) -eq [IO.Path]::GetTempPath().TrimEnd('\') -and
            (Split-Path $actual -Leaf) -match '^frc-[a-f0-9]{8}$') {
            Remove-Item -LiteralPath $actual -Recurse -Force
        }
    }
}
