#!/usr/bin/env bash
# ============================================================================
#  Expo Project Setup Script (SDK 54+)
#  Interactive post-install configuration for Expo projects.
#
#  Supports: npm, pnpm
#  Creates: build scripts, app.json config, build directories, .gitignore
#  Persists: all choices to scripts/.setup-expo.log for resume/reconfig
#
#  Usage: bash scripts/setup-expo.sh
# ============================================================================

set -euo pipefail

# ---------------------------------------------------------------------------
#  Constants & Paths
# ---------------------------------------------------------------------------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
LOG_FILE="$SCRIPT_DIR/.setup-expo.log"
TOTAL_STEPS=8

# ---------------------------------------------------------------------------
#  ANSI Colors & Formatting
# ---------------------------------------------------------------------------
BOLD='\033[1m'
DIM='\033[2m'
UNDERLINE='\033[4m'
RESET='\033[0m'
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
MAGENTA='\033[0;35m'
CYAN='\033[0;36m'
WHITE='\033[1;37m'
BG_BLUE='\033[44m'
BG_GREEN='\033[42m'
BG_RED='\033[41m'
BG_YELLOW='\033[43m'

# ---------------------------------------------------------------------------
#  Terminal Width (responsive layout)
# ---------------------------------------------------------------------------
get_term_width() {
    local w
    w=$(tput cols 2>/dev/null || echo 80)
    # Cap at 100 for readability
    if [ "$w" -gt 100 ]; then w=100; fi
    echo "$w"
}

TERM_WIDTH=$(get_term_width)

# ---------------------------------------------------------------------------
#  Formatting Helper Functions
# ---------------------------------------------------------------------------

# Print a horizontal divider line
divider() {
    local char="${1:-─}"
    local width=$TERM_WIDTH
    printf '%*s\n' "$width" '' | tr ' ' "$char"
}

# Print a colored divider
color_divider() {
    local color="$1"
    local char="${2:-─}"
    echo -e "${color}$(divider "$char")${RESET}"
}

# Print the main header banner
print_banner() {
    echo ""
    color_divider "$CYAN" "═"
    local title="  EXPO PROJECT SETUP  (SDK 54+)"
    local padding=$(( (TERM_WIDTH - ${#title}) / 2 ))
    printf "${CYAN}${BOLD}%*s%s${RESET}\n" "$padding" "" "$title"
    color_divider "$CYAN" "═"
    echo ""
}

# Print a step header with step number
print_step() {
    local step_num="$1"
    local step_title="$2"
    echo ""
    color_divider "$BLUE" "─"
    echo -e "  ${BLUE}${BOLD}[$step_num/$TOTAL_STEPS]${RESET} ${WHITE}${BOLD}$step_title${RESET}"
    color_divider "$BLUE" "─"
}

# Print success message
print_success() {
    echo -e "  ${GREEN}✓${RESET} $1"
}

# Print error message
print_error() {
    echo -e "  ${RED}✗${RESET} $1"
}

# Print warning message
print_warn() {
    echo -e "  ${YELLOW}⚠${RESET} $1"
}

# Print info message
print_info() {
    echo -e "  ${CYAN}ℹ${RESET} $1"
}

# Print a key-value pair (aligned)
print_kv() {
    local key="$1"
    local val="$2"
    printf "  ${DIM}%-28s${RESET} %s\n" "$key:" "$val"
}

# Prompt with default value — stores result in REPLY
prompt_with_default() {
    local prompt_text="$1"
    local default_val="$2"
    local input
    if [ -n "$default_val" ]; then
        echo -en "  ${MAGENTA}▸${RESET} $prompt_text ${DIM}[$default_val]${RESET}: "
    else
        echo -en "  ${MAGENTA}▸${RESET} $prompt_text: "
    fi
    read -r input
    REPLY="${input:-$default_val}"
}

# Prompt yes/no — stores "yes" or "no" in REPLY
prompt_yes_no() {
    local prompt_text="$1"
    local default_val="${2:-yes}"
    local hint
    if [ "$default_val" = "yes" ]; then hint="Y/n"; else hint="y/N"; fi
    local input
    echo -en "  ${MAGENTA}▸${RESET} $prompt_text ${DIM}[$hint]${RESET}: "
    read -r input
    input="${input,,}" # lowercase
    if [ -z "$input" ]; then
        REPLY="$default_val"
    elif [[ "$input" == "y" || "$input" == "yes" ]]; then
        REPLY="yes"
    else
        REPLY="no"
    fi
}

# ---------------------------------------------------------------------------
#  Package Manager Detection
# ---------------------------------------------------------------------------
detect_package_manager() {
    if [ -f "$PROJECT_DIR/pnpm-lock.yaml" ]; then
        PKG_MANAGER="pnpm"
    elif [ -f "$PROJECT_DIR/package-lock.json" ]; then
        PKG_MANAGER="npm"
    else
        # Fallback: check which is available
        if command -v pnpm &>/dev/null; then
            PKG_MANAGER="pnpm"
        else
            PKG_MANAGER="npm"
        fi
    fi
}

# Run package install command (add a dependency)
run_install() {
    local pkg="$1"
    if [ "$PKG_MANAGER" = "pnpm" ]; then
        pnpm exec expo install "$pkg"
    else
        npx expo install "$pkg"
    fi
}

# Get the exec prefix for package.json scripts
get_exec_prefix() {
    if [ "$PKG_MANAGER" = "pnpm" ]; then
        echo "pnpm exec"
    else
        echo "npx"
    fi
}

# ---------------------------------------------------------------------------
#  Expo SDK Version Check (hard block if < 54)
# ---------------------------------------------------------------------------
check_expo_sdk() {
    if [ ! -f "$PROJECT_DIR/package.json" ]; then
        print_error "No package.json found in $PROJECT_DIR"
        print_error "Run this script from an Expo project root."
        exit 1
    fi

    local expo_version
    expo_version=$(node -e "
        const pkg = require('$PROJECT_DIR/package.json');
        const ver = (pkg.dependencies && pkg.dependencies.expo) || '';
        // Extract major version from strings like '~55.0.8', '^54.0.0', '55.0.0'
        const match = ver.match(/(\d+)/);
        console.log(match ? match[1] : '0');
    " 2>/dev/null)

    if [ -z "$expo_version" ] || [ "$expo_version" -lt 54 ] 2>/dev/null; then
        echo ""
        print_error "This script requires ${BOLD}Expo SDK 54 or higher${RESET}."
        print_error "Detected Expo version constraint: $(node -e "
            const pkg = require('$PROJECT_DIR/package.json');
            console.log((pkg.dependencies && pkg.dependencies.expo) || 'not found');
        " 2>/dev/null)"
        print_info "Please upgrade your Expo SDK first:"
        print_info "  npx expo install expo@latest"
        echo ""
        exit 1
    fi

    EXPO_SDK_VERSION="$expo_version"
}

# ---------------------------------------------------------------------------
#  Log File Management
# ---------------------------------------------------------------------------

# Read log file into environment variables
read_log() {
    if [ -f "$LOG_FILE" ]; then
        # Source only KEY=VALUE lines (skip comments and empty lines)
        while IFS='=' read -r key value; do
            # Skip comments and empty lines
            [[ "$key" =~ ^[[:space:]]*# ]] && continue
            [[ -z "$key" ]] && continue
            # Trim whitespace
            key=$(echo "$key" | tr -d '[:space:]')
            # Export the variable
            declare -g "LOG_$key=$value"
        done < "$LOG_FILE"
        return 0
    fi
    return 1
}

# Write current config to log file
write_log() {
    cat > "$LOG_FILE" << LOGEOF
# ============================================================================
#  Expo Setup Configuration Log
#  Generated: $(date '+%Y-%m-%d %H:%M:%S')
#  Script Version: 1.0
# ============================================================================

# Package Manager
PACKAGE_MANAGER=$PKG_MANAGER

# Expo SDK Version
EXPO_SDK_VERSION=$EXPO_SDK_VERSION

# Project Configuration
PROJECT_NAME=$CFG_PROJECT_NAME
BUILD_PREFIX=$CFG_BUILD_PREFIX
BUNDLE_IDENTIFIER=$CFG_BUNDLE_ID
ANDROID_ICON=$CFG_ANDROID_ICON
IOS_ICON=$CFG_IOS_ICON
BUILD_DIR=$CFG_BUILD_DIR

# Step Completion Tracking (1=done, 0=not done)
STEP_1_INSTALL_DEV_CLIENT=$STEP_1_DONE
STEP_2_UPDATE_APP_JSON=$STEP_2_DONE
STEP_3_SETUP_SCRIPTS=$STEP_3_DONE
STEP_4_EAS_LOGIN=$STEP_4_DONE
STEP_5_CREATE_DIRS=$STEP_5_DONE
STEP_6_UPDATE_GITIGNORE=$STEP_6_DONE
STEP_7_CONFIG_PROMPTS=$STEP_7_DONE
STEP_8_COMPLETE=$STEP_8_DONE

# All steps completed flag
ALL_STEPS_COMPLETE=${ALL_COMPLETE:-0}
LOGEOF
}

# Check if a step is already done (from log)
is_step_done() {
    local step_var="LOG_STEP_${1}_DONE"
    [[ "${!step_var:-0}" == "1" ]]
}

# ---------------------------------------------------------------------------
#  Display Current Configuration Summary
# ---------------------------------------------------------------------------
display_config_summary() {
    echo ""
    color_divider "$GREEN" "═"
    echo -e "  ${GREEN}${BOLD}CURRENT CONFIGURATION${RESET}"
    color_divider "$GREEN" "═"
    echo ""
    print_kv "Package Manager" "$PKG_MANAGER"
    print_kv "Expo SDK" "$EXPO_SDK_VERSION"
    print_kv "Project Name" "$CFG_PROJECT_NAME"
    print_kv "Build File Prefix" "$CFG_BUILD_PREFIX"
    print_kv "Bundle Identifier" "$CFG_BUNDLE_ID"
    print_kv "Android Icon" "$CFG_ANDROID_ICON"
    print_kv "iOS Icon" "$CFG_IOS_ICON"
    print_kv "Build Output Directory" "$CFG_BUILD_DIR"
    echo ""

    # Step completion status
    color_divider "$DIM" "─"
    echo -e "  ${BOLD}Step Completion:${RESET}"
    local steps=("Install expo-dev-client" "Update app.json" "Setup build scripts" "EAS login" "Create build dirs" "Update .gitignore" "Config prompts" "Finalize")
    for i in $(seq 1 $TOTAL_STEPS); do
        local var="STEP_${i}_DONE"
        local status="${!var:-0}"
        if [ "$status" = "1" ]; then
            echo -e "    ${GREEN}✓${RESET} Step $i: ${steps[$((i-1))]}"
        else
            echo -e "    ${DIM}○${RESET} Step $i: ${steps[$((i-1))]}"
        fi
    done
    echo ""
}

# ---------------------------------------------------------------------------
#  Display Build Scripts Summary
# ---------------------------------------------------------------------------
display_scripts_summary() {
    echo ""
    color_divider "$CYAN" "═"
    echo -e "  ${CYAN}${BOLD}AVAILABLE BUILD SCRIPTS${RESET}"
    color_divider "$CYAN" "═"
    echo ""

    local run_cmd
    if [ "$PKG_MANAGER" = "pnpm" ]; then run_cmd="pnpm"; else run_cmd="npm run"; fi

    echo -e "  ${YELLOW}${BOLD}Gradlew Builds (Android native)${RESET}"
    echo -e "  ${DIM}Direct native builds using Android Gradle wrapper${RESET}"
    print_kv "  $run_cmd apk" "Cached debug APK"
    print_kv "  $run_cmd apk:release" "Cached release APK"
    print_kv "  $run_cmd apk:clean" "Clean debug APK"
    print_kv "  $run_cmd apk:release:clean" "Clean release APK"
    print_kv "  $run_cmd gradle:clean" "Wipe Gradle cache"
    echo ""

    echo -e "  ${YELLOW}${BOLD}Local Expo Builds${RESET}"
    echo -e "  ${DIM}Build using Expo CLI (expo run:*)${RESET}"
    print_kv "  $run_cmd build:android" "Cached Android build"
    print_kv "  $run_cmd build:android:clean" "Clean Android build"
    print_kv "  $run_cmd build:ios" "Cached iOS build"
    print_kv "  $run_cmd build:ios:clean" "Clean iOS build"
    echo ""

    echo -e "  ${YELLOW}${BOLD}EAS Cloud Builds${RESET}"
    echo -e "  ${DIM}Build on Expo Application Services cloud${RESET}"
    print_kv "  $run_cmd eas:dev" "Dev client (Android)"
    print_kv "  $run_cmd eas:apk" "Preview APK (Android)"
    print_kv "  $run_cmd eas:prod" "Production AAB (Android)"
    print_kv "  $run_cmd eas:dev:ios" "Dev client (iOS)"
    print_kv "  $run_cmd eas:prod:ios" "Production IPA (iOS)"
    echo ""

    echo -e "  ${YELLOW}${BOLD}EAS Local Builds${RESET}"
    echo -e "  ${DIM}Run EAS build process locally (eas build --local)${RESET}"
    print_kv "  $run_cmd eas:local:android" "Cached local Android APK"
    print_kv "  $run_cmd eas:local:android:clean" "Clean local Android APK"
    print_kv "  $run_cmd eas:local:android:dev" "Dev client local Android"
    print_kv "  $run_cmd eas:local:android:dev:clean" "Clean dev local Android"
    print_kv "  $run_cmd eas:local:ios" "Cached local iOS IPA"
    print_kv "  $run_cmd eas:local:ios:clean" "Clean local iOS IPA"
    print_kv "  $run_cmd eas:local:ios:dev" "Dev client local iOS"
    print_kv "  $run_cmd eas:local:ios:dev:clean" "Clean dev local iOS"
    echo ""

    echo -e "  ${DIM}APK output: ${CFG_BUILD_DIR}/android/${CFG_BUILD_PREFIX}_<YYYYMMDDHH:MM>.apk${RESET}"
    echo -e "  ${DIM}IPA output: ${CFG_BUILD_DIR}/ios/${CFG_BUILD_PREFIX}_<YYYYMMDDHH:MM>.ipa${RESET}"
    echo -e "  ${DIM}AAB output: ${CFG_BUILD_DIR}/android/${CFG_BUILD_PREFIX}_<YYYYMMDDHH:MM>.aab${RESET}"
    echo ""
}

# ============================================================================
#  MAIN SCRIPT EXECUTION
# ============================================================================

cd "$PROJECT_DIR"

# Clear screen for clean start
clear 2>/dev/null || true

print_banner

# ---------------------------------------------------------------------------
#  Pre-flight checks
# ---------------------------------------------------------------------------
print_info "Running pre-flight checks..."

# Check Node.js
if ! command -v node &>/dev/null; then
    print_error "Node.js is required but not found in PATH."
    exit 1
fi
print_success "Node.js $(node -v)"

# Check Expo SDK version (hard block)
check_expo_sdk
print_success "Expo SDK $EXPO_SDK_VERSION detected"

# Detect package manager
detect_package_manager
print_success "Package manager: $PKG_MANAGER"

# Check for EAS CLI
if command -v eas &>/dev/null; then
    EAS_AVAILABLE=1
    print_success "EAS CLI $(eas --version 2>/dev/null || echo 'available')"
else
    EAS_AVAILABLE=0
    print_warn "EAS CLI not found (EAS steps will be skipped — install with: npm install -g eas-cli)"
fi

echo ""

# ---------------------------------------------------------------------------
#  Initialize step tracking variables
# ---------------------------------------------------------------------------
STEP_1_DONE=0
STEP_2_DONE=0
STEP_3_DONE=0
STEP_4_DONE=0
STEP_5_DONE=0
STEP_6_DONE=0
STEP_7_DONE=0
STEP_8_DONE=0
ALL_COMPLETE=0

# Default config values (will be overridden by log or prompts)
CFG_PROJECT_NAME=""
CFG_BUILD_PREFIX=""
CFG_BUNDLE_ID=""
CFG_ANDROID_ICON=""
CFG_IOS_ICON=""
CFG_BUILD_DIR=""

# ---------------------------------------------------------------------------
#  Check for existing log (resume / reconfigure)
# ---------------------------------------------------------------------------
RESUME_MODE="fresh"

if read_log 2>/dev/null; then
    # Load saved config as defaults
    CFG_PROJECT_NAME="${LOG_PROJECT_NAME:-}"
    CFG_BUILD_PREFIX="${LOG_BUILD_PREFIX:-}"
    CFG_BUNDLE_ID="${LOG_BUNDLE_IDENTIFIER:-}"
    CFG_ANDROID_ICON="${LOG_ANDROID_ICON:-}"
    CFG_IOS_ICON="${LOG_IOS_ICON:-}"
    CFG_BUILD_DIR="${LOG_BUILD_DIR:-}"

    if [ "${LOG_ALL_STEPS_COMPLETE:-0}" = "1" ]; then
        RESUME_MODE="reconfigure"
        # Load step states for display
        STEP_1_DONE="${LOG_STEP_1_INSTALL_DEV_CLIENT:-1}"
        STEP_2_DONE="${LOG_STEP_2_UPDATE_APP_JSON:-1}"
        STEP_3_DONE="${LOG_STEP_3_SETUP_SCRIPTS:-1}"
        STEP_4_DONE="${LOG_STEP_4_EAS_LOGIN:-1}"
        STEP_5_DONE="${LOG_STEP_5_CREATE_DIRS:-1}"
        STEP_6_DONE="${LOG_STEP_6_UPDATE_GITIGNORE:-1}"
        STEP_7_DONE="${LOG_STEP_7_CONFIG_PROMPTS:-1}"
        STEP_8_DONE="${LOG_STEP_8_COMPLETE:-1}"

        display_config_summary

        echo -e "  ${CYAN}${BOLD}This project has already been configured.${RESET}"
        prompt_yes_no "Run setup again with current values as defaults?" "yes"
        if [ "$REPLY" = "no" ]; then
            display_scripts_summary
            print_success "No changes made. Exiting."
            echo ""
            exit 0
        fi

        # Reset all steps for reconfiguration
        STEP_1_DONE=0
        STEP_2_DONE=0
        STEP_3_DONE=0
        STEP_4_DONE=0
        STEP_5_DONE=0
        STEP_6_DONE=0
        STEP_7_DONE=0
        STEP_8_DONE=0
        ALL_COMPLETE=0
    else
        RESUME_MODE="resume"
        # Load step completion states
        STEP_1_DONE="${LOG_STEP_1_INSTALL_DEV_CLIENT:-0}"
        STEP_2_DONE="${LOG_STEP_2_UPDATE_APP_JSON:-0}"
        STEP_3_DONE="${LOG_STEP_3_SETUP_SCRIPTS:-0}"
        STEP_4_DONE="${LOG_STEP_4_EAS_LOGIN:-0}"
        STEP_5_DONE="${LOG_STEP_5_CREATE_DIRS:-0}"
        STEP_6_DONE="${LOG_STEP_6_UPDATE_GITIGNORE:-0}"
        STEP_7_DONE="${LOG_STEP_7_CONFIG_PROMPTS:-0}"
        STEP_8_DONE="${LOG_STEP_8_COMPLETE:-0}"

        display_config_summary

        echo -e "  ${YELLOW}${BOLD}Incomplete setup detected. Resuming from where you left off.${RESET}"
        echo ""
    fi
else
    RESUME_MODE="fresh"
    print_info "No previous configuration found. Starting fresh setup."
    echo ""
fi

# ---------------------------------------------------------------------------
#  Read current values from project files (for defaults)
# ---------------------------------------------------------------------------
if [ -z "$CFG_PROJECT_NAME" ]; then
    CFG_PROJECT_NAME=$(node -e "console.log(require('./package.json').name || '')" 2>/dev/null)
fi

if [ -z "$CFG_BUILD_PREFIX" ]; then
    CFG_BUILD_PREFIX="$CFG_PROJECT_NAME"
fi

if [ -z "$CFG_BUNDLE_ID" ]; then
    CFG_BUNDLE_ID=$(node -e "
        const app = require('./app.json');
        const id = (app.expo && app.expo.android && app.expo.android.package) ||
                   (app.expo && app.expo.ios && app.expo.ios.bundleIdentifier) || '';
        console.log(id);
    " 2>/dev/null)
    if [ -z "$CFG_BUNDLE_ID" ] && [ -n "$CFG_PROJECT_NAME" ]; then
        # Generate default from project name (replace hyphens/underscores with dots)
        local_name=$(echo "$CFG_PROJECT_NAME" | tr '-' '.' | tr '_' '.')
        CFG_BUNDLE_ID="com.${local_name}.app"
    fi
fi

if [ -z "$CFG_ANDROID_ICON" ]; then
    CFG_ANDROID_ICON=$(node -e "
        const app = require('./app.json');
        console.log((app.expo && app.expo.icon) || './assets/images/icon.png');
    " 2>/dev/null)
fi

if [ -z "$CFG_IOS_ICON" ]; then
    CFG_IOS_ICON=$(node -e "
        const app = require('./app.json');
        console.log((app.expo && app.expo.ios && app.expo.ios.icon) || './assets/expo.icon');
    " 2>/dev/null)
fi

if [ -z "$CFG_BUILD_DIR" ]; then
    CFG_BUILD_DIR="builds"
fi

# =========================================================================
#  STEP 1: Configuration Prompts
# =========================================================================
if [ "$STEP_7_DONE" != "1" ]; then
    print_step "1" "Project Configuration"
    echo ""

    # Project name
    prompt_with_default "Project name" "$CFG_PROJECT_NAME"
    CFG_PROJECT_NAME="$REPLY"

    # Build file prefix
    prompt_with_default "Build output filename prefix" "${CFG_BUILD_PREFIX:-$CFG_PROJECT_NAME}"
    CFG_BUILD_PREFIX="$REPLY"

    # Bundle identifier
    while true; do
        prompt_with_default "Bundle identifier (android.package & ios.bundleIdentifier)" "$CFG_BUNDLE_ID"
        CFG_BUNDLE_ID="$REPLY"
        # Validate: must be reverse domain (at least two segments, alphanumeric + dots)
        if [[ "$CFG_BUNDLE_ID" =~ ^[a-zA-Z][a-zA-Z0-9]*(\.[a-zA-Z][a-zA-Z0-9]*)+$ ]]; then
            break
        else
            print_error "Invalid format. Use reverse domain notation (e.g., com.mycompany.myapp)"
        fi
    done

    # Android icon path
    prompt_with_default "Android icon path" "$CFG_ANDROID_ICON"
    CFG_ANDROID_ICON="$REPLY"
    if [ ! -e "$PROJECT_DIR/$CFG_ANDROID_ICON" ] && [ ! -e "$CFG_ANDROID_ICON" ]; then
        print_warn "File not found: $CFG_ANDROID_ICON (you can add it later)"
    fi

    # iOS icon path
    prompt_with_default "iOS icon path" "$CFG_IOS_ICON"
    CFG_IOS_ICON="$REPLY"
    if [ ! -e "$PROJECT_DIR/$CFG_IOS_ICON" ] && [ ! -e "$CFG_IOS_ICON" ]; then
        print_warn "File not found: $CFG_IOS_ICON (you can add it later)"
    fi

    # Build output directory
    prompt_with_default "Build output directory" "$CFG_BUILD_DIR"
    CFG_BUILD_DIR="$REPLY"

    echo ""
    print_success "Configuration captured."
    STEP_7_DONE=1
    write_log
fi

# =========================================================================
#  STEP 2: Install expo-dev-client
# =========================================================================
if [ "$STEP_1_DONE" != "1" ]; then
    print_step "2" "Install expo-dev-client"

    # Check if already installed
    HAS_DEV_CLIENT=$(node -e "
        const pkg = require('./package.json');
        const deps = pkg.dependencies || {};
        const devDeps = pkg.devDependencies || {};
        console.log(deps['expo-dev-client'] || devDeps['expo-dev-client'] ? 'yes' : 'no');
    " 2>/dev/null)

    if [ "$HAS_DEV_CLIENT" = "yes" ]; then
        print_success "expo-dev-client is already installed. Skipping."
    else
        print_info "Installing expo-dev-client..."
        echo ""
        if run_install expo-dev-client; then
            print_success "expo-dev-client installed successfully."
        else
            print_error "Failed to install expo-dev-client."
            print_info "You can install it manually later: $(get_exec_prefix) expo install expo-dev-client"
        fi
    fi

    STEP_1_DONE=1
    write_log
fi

# =========================================================================
#  STEP 3: Update app.json
# =========================================================================
if [ "$STEP_2_DONE" != "1" ]; then
    print_step "3" "Update app.json"

    node -e "
        const fs = require('fs');
        const path = require('path');
        const appJsonPath = path.join('$PROJECT_DIR', 'app.json');
        const appJson = JSON.parse(fs.readFileSync(appJsonPath, 'utf8'));

        // Ensure expo object exists
        appJson.expo = appJson.expo || {};

        // Set top-level icon for Android
        appJson.expo.icon = '$CFG_ANDROID_ICON';

        // Set Android package
        appJson.expo.android = appJson.expo.android || {};
        appJson.expo.android.package = '$CFG_BUNDLE_ID';

        // Set iOS bundle identifier and icon
        appJson.expo.ios = appJson.expo.ios || {};
        appJson.expo.ios.bundleIdentifier = '$CFG_BUNDLE_ID';
        appJson.expo.ios.icon = '$CFG_IOS_ICON';

        fs.writeFileSync(appJsonPath, JSON.stringify(appJson, null, 2) + '\n');
        console.log('OK');
    " 2>/dev/null

    if [ $? -eq 0 ]; then
        print_success "app.json updated:"
        print_kv "android.package" "$CFG_BUNDLE_ID"
        print_kv "ios.bundleIdentifier" "$CFG_BUNDLE_ID"
        print_kv "icon (Android)" "$CFG_ANDROID_ICON"
        print_kv "ios.icon" "$CFG_IOS_ICON"
    else
        print_error "Failed to update app.json. Please update manually."
    fi

    STEP_2_DONE=1
    write_log
fi

# =========================================================================
#  STEP 4: Setup package.json build scripts
# =========================================================================
if [ "$STEP_3_DONE" != "1" ]; then
    print_step "4" "Setup Build Scripts in package.json"

    EXEC_PREFIX=$(get_exec_prefix)
    BUILD_DIR="$CFG_BUILD_DIR"
    PREFIX="$CFG_BUILD_PREFIX"

    node -e "
        const fs = require('fs');
        const path = require('path');
        const pkgPath = path.join('$PROJECT_DIR', 'package.json');
        const pkg = JSON.parse(fs.readFileSync(pkgPath, 'utf8'));
        const execPrefix = '$EXEC_PREFIX';
        const buildDir = '$BUILD_DIR';
        const prefix = '$PREFIX';

        pkg.scripts = pkg.scripts || {};

        // Helper: timestamp pattern for filenames
        const ts = '\$(date +%Y%m%d%H:%M)';

        // ── Gradlew builds (Android native) ──────────────────────
        // Cached debug APK
        pkg.scripts['apk'] =
            'cd android && ./gradlew assembleDebug && cd .. && ' +
            'mkdir -p ' + buildDir + '/android && ' +
            'cp android/app/build/outputs/apk/debug/app-debug.apk ' +
            '\"' + buildDir + '/android/' + prefix + '_' + ts + '.apk\"';

        // Cached release APK
        pkg.scripts['apk:release'] =
            'cd android && ./gradlew assembleRelease && cd .. && ' +
            'mkdir -p ' + buildDir + '/android && ' +
            'cp android/app/build/outputs/apk/release/app-release.apk ' +
            '\"' + buildDir + '/android/' + prefix + '_' + ts + '.apk\"';

        // Clean debug APK (gradle clean + build)
        pkg.scripts['apk:clean'] =
            'cd android && ./gradlew clean && ./gradlew assembleDebug && cd .. && ' +
            'mkdir -p ' + buildDir + '/android && ' +
            'cp android/app/build/outputs/apk/debug/app-debug.apk ' +
            '\"' + buildDir + '/android/' + prefix + '_' + ts + '.apk\"';

        // Clean release APK
        pkg.scripts['apk:release:clean'] =
            'cd android && ./gradlew clean && ./gradlew assembleRelease && cd .. && ' +
            'mkdir -p ' + buildDir + '/android && ' +
            'cp android/app/build/outputs/apk/release/app-release.apk ' +
            '\"' + buildDir + '/android/' + prefix + '_' + ts + '.apk\"';

        // Gradle clean only
        pkg.scripts['gradle:clean'] = 'cd android && ./gradlew clean';

        // ── Local Expo builds ────────────────────────────────────
        // Cached Android (expo run:android)
        pkg.scripts['build:android'] =
            execPrefix + ' expo run:android && ' +
            'mkdir -p ' + buildDir + '/android && ' +
            'cp android/app/build/outputs/apk/debug/app-debug.apk ' +
            '\"' + buildDir + '/android/' + prefix + '_' + ts + '.apk\"';

        // Clean Android (prebuild --clean + run)
        pkg.scripts['build:android:clean'] =
            execPrefix + ' expo prebuild --clean && ' +
            execPrefix + ' expo run:android && ' +
            'mkdir -p ' + buildDir + '/android && ' +
            'cp android/app/build/outputs/apk/debug/app-debug.apk ' +
            '\"' + buildDir + '/android/' + prefix + '_' + ts + '.apk\"';

        // Cached iOS (no file copy — installs to simulator/device)
        pkg.scripts['build:ios'] = execPrefix + ' expo run:ios';

        // Clean iOS (no file copy)
        pkg.scripts['build:ios:clean'] =
            execPrefix + ' expo prebuild --clean && ' +
            execPrefix + ' expo run:ios';

        // ── EAS Cloud builds ─────────────────────────────────────
        // Development client Android
        pkg.scripts['eas:dev'] =
            'mkdir -p ' + buildDir + '/android && ' +
            'eas build --profile development --platform android ' +
            '--output \"' + buildDir + '/android/' + prefix + '_' + ts + '.apk\"';

        // Preview APK Android
        pkg.scripts['eas:apk'] =
            'mkdir -p ' + buildDir + '/android && ' +
            'eas build --profile preview --platform android ' +
            '--output \"' + buildDir + '/android/' + prefix + '_' + ts + '.apk\"';

        // Production AAB Android
        pkg.scripts['eas:prod'] =
            'mkdir -p ' + buildDir + '/android && ' +
            'eas build --profile production --platform android ' +
            '--output \"' + buildDir + '/android/' + prefix + '_' + ts + '.aab\"';

        // Development client iOS
        pkg.scripts['eas:dev:ios'] =
            'mkdir -p ' + buildDir + '/ios && ' +
            'eas build --profile development --platform ios ' +
            '--output \"' + buildDir + '/ios/' + prefix + '_' + ts + '.ipa\"';

        // Production iOS
        pkg.scripts['eas:prod:ios'] =
            'mkdir -p ' + buildDir + '/ios && ' +
            'eas build --profile production --platform ios ' +
            '--output \"' + buildDir + '/ios/' + prefix + '_' + ts + '.ipa\"';

        // ── EAS Local builds ─────────────────────────────────────
        // Cached local Android (preview profile = APK)
        pkg.scripts['eas:local:android'] =
            'mkdir -p ' + buildDir + '/android && ' +
            'eas build --platform android --profile preview --local ' +
            '--output \"' + buildDir + '/android/' + prefix + '_' + ts + '.apk\"';

        // Clean local Android (preview)
        pkg.scripts['eas:local:android:clean'] =
            'mkdir -p ' + buildDir + '/android && ' +
            'eas build --platform android --profile preview --local --clear-cache ' +
            '--output \"' + buildDir + '/android/' + prefix + '_' + ts + '.apk\"';

        // Development client local Android
        pkg.scripts['eas:local:android:dev'] =
            'mkdir -p ' + buildDir + '/android && ' +
            'eas build --platform android --profile development --local ' +
            '--output \"' + buildDir + '/android/' + prefix + '_' + ts + '.apk\"';

        // Clean development client local Android
        pkg.scripts['eas:local:android:dev:clean'] =
            'mkdir -p ' + buildDir + '/android && ' +
            'eas build --platform android --profile development --local --clear-cache ' +
            '--output \"' + buildDir + '/android/' + prefix + '_' + ts + '.apk\"';

        // Cached local iOS (preview)
        pkg.scripts['eas:local:ios'] =
            'mkdir -p ' + buildDir + '/ios && ' +
            'eas build --platform ios --profile preview --local ' +
            '--output \"' + buildDir + '/ios/' + prefix + '_' + ts + '.ipa\"';

        // Clean local iOS (preview)
        pkg.scripts['eas:local:ios:clean'] =
            'mkdir -p ' + buildDir + '/ios && ' +
            'eas build --platform ios --profile preview --local --clear-cache ' +
            '--output \"' + buildDir + '/ios/' + prefix + '_' + ts + '.ipa\"';

        // Development client local iOS
        pkg.scripts['eas:local:ios:dev'] =
            'mkdir -p ' + buildDir + '/ios && ' +
            'eas build --platform ios --profile development --local ' +
            '--output \"' + buildDir + '/ios/' + prefix + '_' + ts + '.ipa\"';

        // Clean development client local iOS
        pkg.scripts['eas:local:ios:dev:clean'] =
            'mkdir -p ' + buildDir + '/ios && ' +
            'eas build --platform ios --profile development --local --clear-cache ' +
            '--output \"' + buildDir + '/ios/' + prefix + '_' + ts + '.ipa\"';

        fs.writeFileSync(pkgPath, JSON.stringify(pkg, null, 2) + '\n');
        console.log('OK');
    " 2>/dev/null

    if [ $? -eq 0 ]; then
        print_success "Build scripts added to package.json:"
        echo ""
        echo -e "    ${DIM}Gradlew:    apk, apk:release, apk:clean, apk:release:clean, gradle:clean${RESET}"
        echo -e "    ${DIM}Expo:       build:android, build:android:clean, build:ios, build:ios:clean${RESET}"
        echo -e "    ${DIM}EAS Cloud:  eas:dev, eas:apk, eas:prod, eas:dev:ios, eas:prod:ios${RESET}"
        echo -e "    ${DIM}EAS Local:  eas:local:android{,:clean,:dev,:dev:clean}${RESET}"
        echo -e "    ${DIM}            eas:local:ios{,:clean,:dev,:dev:clean}${RESET}"
    else
        print_error "Failed to update package.json scripts."
    fi

    STEP_3_DONE=1
    write_log
fi

# =========================================================================
#  STEP 5: EAS Login Check
# =========================================================================
if [ "$STEP_4_DONE" != "1" ]; then
    print_step "5" "EAS Login"

    if [ "$EAS_AVAILABLE" = "0" ]; then
        print_warn "EAS CLI not installed. Skipping login check."
        print_info "Install later with: npm install -g eas-cli"
        print_info "Then login with:    eas login"
        STEP_4_DONE=1
        write_log
    else
        # Save log before this step (checkpoint in case user exits)
        write_log

        EAS_LOGGED_IN=0
        while [ "$EAS_LOGGED_IN" = "0" ]; do
            # Check current login status
            EAS_USER=$(eas whoami 2>/dev/null || echo "")

            if [ -n "$EAS_USER" ]; then
                print_success "Logged in to EAS as: ${BOLD}$EAS_USER${RESET}"
                EAS_LOGGED_IN=1
            else
                echo ""
                print_warn "You are not logged in to EAS."
                echo ""
                echo -e "  To login, run this command in another terminal:"
                echo ""
                echo -e "    ${WHITE}${BOLD}eas login${RESET}"
                echo ""
                echo -e "  ${DIM}After logging in, come back here and press Enter.${RESET}"
                echo -e "  ${DIM}Type 'skip' to skip this step (you can run the script again later).${RESET}"
                echo ""
                echo -en "  ${MAGENTA}▸${RESET} Press Enter when ready, or type 'skip': "
                read -r eas_response

                if [ "${eas_response,,}" = "skip" ]; then
                    print_warn "EAS login skipped. Run this script again to complete."
                    # Do NOT mark step done — will resume here
                    write_log
                    echo ""
                    print_info "Progress saved. Run the script again to resume."
                    echo ""
                    exit 0
                fi
            fi
        done

        STEP_4_DONE=1
        write_log
    fi
fi

# =========================================================================
#  STEP 6: Create Build Directories
# =========================================================================
if [ "$STEP_5_DONE" != "1" ]; then
    print_step "6" "Create Build Directories"

    mkdir -p "$PROJECT_DIR/$CFG_BUILD_DIR/android"
    mkdir -p "$PROJECT_DIR/$CFG_BUILD_DIR/ios"

    print_success "Created: $CFG_BUILD_DIR/android/"
    print_success "Created: $CFG_BUILD_DIR/ios/"

    STEP_5_DONE=1
    write_log
fi

# =========================================================================
#  STEP 7: Update .gitignore
# =========================================================================
if [ "$STEP_6_DONE" != "1" ]; then
    print_step "7" "Update .gitignore"

    GITIGNORE_FILE="$PROJECT_DIR/.gitignore"
    CHANGED=0

    # Create .gitignore if it doesn't exist
    if [ ! -f "$GITIGNORE_FILE" ]; then
        touch "$GITIGNORE_FILE"
    fi

    # Add setup script log entry
    if ! grep -qF "scripts/.setup-expo.log" "$GITIGNORE_FILE"; then
        echo "" >> "$GITIGNORE_FILE"
        echo "# Expo setup script log" >> "$GITIGNORE_FILE"
        echo "scripts/.setup-expo.log" >> "$GITIGNORE_FILE"
        CHANGED=1
        print_success "Added scripts/.setup-expo.log to .gitignore"
    else
        print_info "scripts/.setup-expo.log already in .gitignore"
    fi

    # Add setup script itself
    if ! grep -qF "scripts/setup-expo.sh" "$GITIGNORE_FILE"; then
        echo "" >> "$GITIGNORE_FILE"
        echo "# Expo setup script" >> "$GITIGNORE_FILE"
        echo "scripts/setup-expo.sh" >> "$GITIGNORE_FILE"
        CHANGED=1
        print_success "Added scripts/setup-expo.sh to .gitignore"
    else
        print_info "scripts/setup-expo.sh already in .gitignore"
    fi

    # Add build artifacts directory
    if ! grep -qF "builds/" "$GITIGNORE_FILE"; then
        echo "" >> "$GITIGNORE_FILE"
        echo "# Build artifacts" >> "$GITIGNORE_FILE"
        echo "builds/" >> "$GITIGNORE_FILE"
        CHANGED=1
        print_success "Added builds/ to .gitignore"
    else
        print_info "builds/ already in .gitignore"
    fi

    if [ "$CHANGED" = "0" ]; then
        print_info "All entries already present in .gitignore"
    fi

    STEP_6_DONE=1
    write_log
fi

# =========================================================================
#  STEP 8: Finalize & Summary
# =========================================================================
if [ "$STEP_8_DONE" != "1" ]; then
    print_step "8" "Finalize Setup"

    STEP_8_DONE=1
    ALL_COMPLETE=1
    write_log

    print_success "All steps completed successfully!"
fi

# ---------------------------------------------------------------------------
#  Final Summary
# ---------------------------------------------------------------------------
display_config_summary
display_scripts_summary

color_divider "$GREEN" "═"
echo -e "  ${GREEN}${BOLD}SETUP COMPLETE${RESET}"
color_divider "$GREEN" "═"
echo ""
print_info "Run this script again at any time to reconfigure."
print_info "Configuration saved to: scripts/.setup-expo.log"
echo ""
