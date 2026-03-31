# Expo Project Setup Script

A simple bash script to post install setup expo project to have proper configuration for development and production builds. this is actually collection of scripts i used, combined and cleaned up into one for easy reuse.

* uses bash and node to setup the build scripts and configuration files. No external dependencies required.
* supports both npm and pnpm (detects which is used in the project and uses it for installs)
* adds a comprehensive set of build scripts for local and EAS builds, with caching and clean options.
* saves configuration and step completion status to a log file for resuming later if needed.

Tested on kubuntu 24.04 LTS with bash. Should work on any Unix-like system with bash and node installed. Have not tested on macOS but should work as well.

## Why?

1. I hated modifying my expo projects manually again and again to setup build scripts, configuration, and directories when i wanted to run test/run experimental app ideas. 

2. I don't trust gradle's caching and wanted a simple way to do clean builds without having to remember all the commands. :)

3. i exclusively use local apk builds for testing and wanted a simple way to do that without having to type long commands or remember flags.

## Usage

Single line command to setup the script, just run this in your project directory:
```bash
mkdir -p scripts && curl -fsSL https://raw.githubusercontent.com/nema138/Expo_project_setup_script/main/setup-expo.sh -o scripts/setup-expo.sh && chmod +x scripts/setup-expo.sh && ./scripts/setup-expo.sh
```

Or if you don't have curl or want to review the script first, you can do it manually:

1. Clone the repository or copy the script to your project directory.
2. Make the script executable:
    ```bash
    chmod +x setup-expo.sh
    ```
3. Run the script:
    ```bash
    ./setup-expo.sh
    ```
4. Follow the prompts to configure your project.

## Features

1. Checks for required tools (Node.js, Expo SDK).
2. Prompts for project configuration (name, bundle ID, icons, build directory).
3. Installs `expo-dev-client` if not already installed.
4. Updates `app.json` with provided configuration.
5. Adds build scripts to `package.json` for various build commands.
6. Checks EAS login status and prompts user to login if not already.
7. Creates build output directories with proper structure and datetime-stamped filenames.
8. Updates `.gitignore` to exclude build artifacts and setup files.
9. Saves configuration and step completion status to a log file for resuming later.
10. Displays a summary of the configuration and available build scripts at the end.

## Build Scripts Added

- Gradlew builds (Android native):
    - `apk`: Cached debug APK
    - `apk:release`: Cached release APK
    - `apk:clean`: Clean debug APK
    - `apk:release:clean`: Clean release APK
    - `gradle:clean`: Wipe Gradle cache

- Local Expo builds:
    - `build:android`: Cached Android build
    - `build:android:clean`: Clean Android build
    - `build:ios`: Cached iOS build
    - `build:ios:clean`: Clean iOS build

- EAS Cloud builds:
    - `eas:dev`: Dev client (Android)
    - `eas:apk`: Preview APK (Android)
    - `eas:prod`: Production AAB (Android)
    - `eas:dev:ios`: Dev client (iOS)
    - `eas:prod:ios`: Production IPA (iOS)

- EAS Local builds:
    - `eas:local:android`: Cached local Android APK
    - `eas:local:android:clean`: Clean local Android APK
    - `eas:local:android:dev`: Dev client local Android
    - `eas:local:android:dev:clean`: Clean dev local Android
    - `eas:local:ios`: Cached local iOS IPA
    - `eas:local:ios:clean`: Clean local iOS IPA
    - `eas:local:ios:dev`: Dev client local iOS
    - `eas:local:ios:dev:clean`: Clean dev local iOS

## Notes

1. You can (And should!) only use needed scripts for your workflow. The script adds a lot of commands for different build scenarios, but you can remove any that you don't need from `package.json` after setup.
2. The script is idempotent and can be run multiple times. It will detect existing configuration and allow you to reconfigure or resume incomplete setup.
3. Make sure to have EAS CLI installed and be logged in to use the EAS
