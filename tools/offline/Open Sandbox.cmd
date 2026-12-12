@echo off
setlocal DisableDelayedExpansion
set "GRADLE_USER_HOME=%~dp0gradle-home"
set "JAVA_HOME=%PUBLIC%\wpilib\2026\jdk"
set "EDITOR_CMD=%PUBLIC%\wpilib\2026\frccode\frccode2026.cmd"
set "repo=%~1"
if not defined repo set /p "repo=Paste the folder path of your team Git clone: "
if not defined repo exit /b 1
set "repo=%repo:"=%"
cd /d "%repo%" || goto failed
git ls-files --error-unmatch -- gradlew.bat >nul 2>nul
if errorlevel 1 (
    echo Choose the folder in your Git checkout that contains the tracked gradlew.bat.
    goto failed
)
if not exist "%EDITOR_CMD%" (
    echo Install WPILib 2026 for Windows first.
    goto failed
)
if not exist "%GRADLE_USER_HOME%\init.gradle" (
    echo Extract the entire dependency kit before opening the launcher.
    goto failed
)
call ".\gradlew.bat" --offline build
if errorlevel 1 goto failed
powershell.exe -NoProfile -Command ^
  "$ErrorActionPreference='Stop';" ^
  "$path=(Get-Location).ProviderPath; $bytes=[Text.Encoding]::UTF8.GetBytes($path.ToUpperInvariant());" ^
  "$id=[BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash($bytes)).Replace('-','');" ^
  "$dir=Join-Path $env:GRADLE_USER_HOME 'workspaces'; [IO.Directory]::CreateDirectory($dir) | Out-Null;" ^
  "$file=Join-Path $dir ($id+'.code-workspace');" ^
  "$settings=@{'java.import.gradle.user.home'=$env:GRADLE_USER_HOME; 'java.import.gradle.java.home'=$env:JAVA_HOME; 'java.import.gradle.offline.enabled'=$true; 'terminal.integrated.env.windows'=@{GRADLE_USER_HOME=$env:GRADLE_USER_HOME; JAVA_HOME=$env:JAVA_HOME}};" ^
  "@{folders=@(@{path=$path});settings=$settings} | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $file -Encoding UTF8;" ^
  "& $env:EDITOR_CMD $file; exit $LASTEXITCODE"
if errorlevel 1 goto failed
exit /b 0

:failed
pause
exit /b 1
