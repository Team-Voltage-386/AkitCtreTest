# Offline dependencies for team Git clones

The Windows x64 dependency kit contains the Gradle distribution, plugins, and libraries needed to build this WPILib project and run desktop simulation. Students get the code and its history directly from the team repository.

## Student setup

1. Install Git and the team's 2026 WPILib for Windows. Installations can be shared on USB. [WPILib offline installation instructions](https://docs.wpilib.org/en/stable/docs/zero-to-robot/step-2/offline-installation-preparations.html)
2. Extract **student-sandbox.zip** once per dependency version to a short, writable folder such as `C:\FRC\Kit-2026.1`. Keep the launcher and `gradle-home` together.
3. Clone the team repository from GitHub wherever you normally keep projects. An existing clone works too.
4. Double-click **Open Sandbox.cmd** and paste the path to the clone folder containing `gradlew.bat`, or drag that folder onto the launcher. It checks that Git tracks the wrapper, builds offline, and opens the checkout in WPILib VS Code. Use **WPILib: Simulate Robot Code** to start desktop simulation.

After the first launch, you can reopen that saved workspace from **File → Open Recent** in WPILib VS Code. Use the branch picker, commit, pull, and push as usual. The kit's offline setting applies to Gradle dependency resolution. Git continues to use the clone's normal remote and credentials.

One kit serves multiple clones and branches, provided the cache includes the wrapper, plugins, WPILib, vendor versions, and other dependencies their tasks request. When dependencies change, extract the matching release kit to a new folder and run its launcher against the same checkout.

## Using a terminal

The launched workspace's integrated terminal uses the kit automatically. In a separate PowerShell session, select the kit explicitly before building from your checkout.

```powershell
$env:GRADLE_USER_HOME = 'C:\FRC\Kit-2026.1\gradle-home'
$env:JAVA_HOME = "$env:PUBLIC\wpilib\2026\jdk"
.\gradlew.bat --offline build
```

## Make or update a class ZIP

Push a tag such as `v2026.1` to a revision containing the packaging workflow. GitHub Actions builds that revision, verifies the ZIP offline, then attaches `student-sandbox.zip` to the matching GitHub Release. It creates the release if needed. Download the ZIP from **Releases** for distribution by USB or school file share.

For a one-off branch build, use **Actions → Package Windows student sandbox → Run workflow**. Download the workflow artifact and extract the inner `student-sandbox.zip`. Manual runs produce an artifact only.

You can also build the same ZIP on a connected Windows x64 computer with Git and JDK 17. The script uses the WPILib 2026 JDK when installed. Run this from the project root in PowerShell.

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\tools\offline\package.ps1
```

The packager builds a temporary copy, resolves the dependencies, extracts the resulting dependency ZIP, and uses it to repeat the build and dependency resolution offline in a separate Git clone. A successful run writes `build\student-sandbox.zip`. The sandbox skips Spotless formatting and its checks so the formatter doesn't need to provision tooling on student machines.

To update a library, use WPILib's vendor manager on a connected mentor computer, commit the updated `vendordeps` files, and regenerate the ZIP from that revision. The same process applies after changing Gradle plugins or Java dependencies. Label each distributed ZIP with its project tag or date. Students keep their existing Git clones when they switch kits. [WPILib vendor library management](https://docs.wpilib.org/en/stable/docs/software/vscode-overview/3rd-party-libraries.html)
