#!/usr/bin/env bash

# ============================================================================
# MACOS SETTINGS
# ============================================================================
# Configures macOS defaults for a developer workstation.
# Supports --dry-run to inspect every change without running defaults/sudo.
# ============================================================================

set -euo pipefail

GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

DRY_RUN=0

usage() {
    cat <<EOF
Usage: ./scripts/macos.sh [options]

Options:
  --dry-run   Print planned macOS settings without applying them
  -h, --help  Show this help message
EOF
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --dry-run) DRY_RUN=1 ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            printf 'Unknown option: %s\n\n' "$1" >&2
            usage >&2
            exit 2
            ;;
    esac
    shift
done

print_success() {
    printf '%b✓%b %s\n' "$GREEN" "$NC" "$1"
}

print_info() {
    printf '%bℹ%b %s\n' "$BLUE" "$NC" "$1"
}

run_cmd() {
    if [ "$DRY_RUN" -eq 1 ]; then
        printf '[dry-run]'
        local arg
        for arg in "$@"; do
            printf ' %q' "$arg"
        done
        printf '\n'
        return 0
    fi
    "$@"
}

print_info "Configuring macOS settings..."

if [ "$DRY_RUN" -eq 0 ]; then
    osascript -e 'tell application "System Settings" to quit' >/dev/null 2>&1 || true
    sudo -v
    while true; do
        sudo -n true
        sleep 60
        kill -0 "$$" || exit
    done 2>/dev/null &
else
    print_info "[dry-run] Would close System Settings and refresh sudo credentials"
fi

# ============================================================================
# GENERAL UI/UX
# ============================================================================

print_info "Configuring General UI/UX..."

if [ "$DRY_RUN" -eq 1 ]; then
    print_info "[dry-run] Would run: sudo nvram SystemAudioVolume=\" \""
else
    sudo nvram SystemAudioVolume=" " 2>/dev/null || true
fi
print_success "Configured boot sound preference"

run_cmd defaults write NSGlobalDomain NSNavPanelExpandedStateForSaveMode -bool true
run_cmd defaults write NSGlobalDomain NSNavPanelExpandedStateForSaveMode2 -bool true
print_success "Expanded save panel by default"

run_cmd defaults write NSGlobalDomain PMPrintingExpandedStateForPrint -bool true
run_cmd defaults write NSGlobalDomain PMPrintingExpandedStateForPrint2 -bool true
print_success "Expanded print panel by default"

run_cmd defaults write NSGlobalDomain NSDocumentSaveNewDocumentsToCloud -bool false
print_success "Save to disk by default"

run_cmd defaults write NSGlobalDomain NSAutomaticCapitalizationEnabled -bool false
run_cmd defaults write NSGlobalDomain NSAutomaticDashSubstitutionEnabled -bool false
run_cmd defaults write NSGlobalDomain NSAutomaticPeriodSubstitutionEnabled -bool false
run_cmd defaults write NSGlobalDomain NSAutomaticQuoteSubstitutionEnabled -bool false
run_cmd defaults write NSGlobalDomain NSAutomaticSpellingCorrectionEnabled -bool false
print_success "Disabled automatic text substitutions and auto-correct"

# ============================================================================
# KEYBOARD
# ============================================================================

print_info "Configuring Keyboard..."

run_cmd defaults write NSGlobalDomain AppleKeyboardUIMode -int 3
run_cmd defaults write NSGlobalDomain KeyRepeat -int 2
run_cmd defaults write NSGlobalDomain InitialKeyRepeat -int 15
print_success "Configured full keyboard access and fast key repeat"

# ============================================================================
# TRACKPAD
# ============================================================================

print_info "Configuring Trackpad..."

run_cmd defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad Clicking -bool true
run_cmd defaults -currentHost write NSGlobalDomain com.apple.mouse.tapBehavior -int 1
run_cmd defaults write NSGlobalDomain com.apple.mouse.tapBehavior -int 1
print_success "Enabled tap to click"

# ============================================================================
# FINDER
# ============================================================================

print_info "Configuring Finder..."

run_cmd defaults write com.apple.finder AppleShowAllFiles -bool true
run_cmd defaults write NSGlobalDomain AppleShowAllExtensions -bool true
run_cmd defaults write com.apple.finder ShowStatusBar -bool true
run_cmd defaults write com.apple.finder ShowPathbar -bool true
run_cmd defaults write com.apple.finder _FXSortFoldersFirst -bool true
run_cmd defaults write com.apple.finder FXDefaultSearchScope -string "SCcf"
run_cmd defaults write com.apple.finder FXEnableExtensionChangeWarning -bool false
run_cmd defaults write com.apple.desktopservices DSDontWriteNetworkStores -bool true
run_cmd defaults write com.apple.desktopservices DSDontWriteUSBStores -bool true
run_cmd defaults write com.apple.finder FXPreferredViewStyle -string "Nlsv"
run_cmd chflags nohidden "$HOME/Library"
run_cmd sudo chflags nohidden /Volumes
print_success "Configured Finder defaults"

# ============================================================================
# DOCK
# ============================================================================

print_info "Configuring Dock..."

run_cmd defaults write com.apple.dock tilesize -int 48
run_cmd defaults write com.apple.dock minimize-to-application -bool true
run_cmd defaults write com.apple.dock show-process-indicators -bool true
run_cmd defaults write com.apple.dock launchanim -bool false
run_cmd defaults write com.apple.dock expose-animation-duration -float 0.1
run_cmd defaults write com.apple.dock mru-spaces -bool false
run_cmd defaults write com.apple.dock autohide -bool true
run_cmd defaults write com.apple.dock autohide-delay -float 0
run_cmd defaults write com.apple.dock showhidden -bool true
print_success "Configured Dock defaults"

# ============================================================================
# SCREENSHOTS
# ============================================================================

print_info "Configuring Screenshots..."

run_cmd defaults write com.apple.screencapture location -string "${HOME}/Desktop"
run_cmd defaults write com.apple.screencapture type -string "png"
run_cmd defaults write com.apple.screencapture disable-shadow -bool true
print_success "Configured Screenshot defaults"

# ============================================================================
# TERMINAL
# ============================================================================

print_info "Configuring Terminal..."

run_cmd defaults write com.apple.terminal StringEncodings -array 4
run_cmd defaults write com.apple.terminal SecureKeyboardEntry -bool true
print_success "Configured Terminal defaults"

# ============================================================================
# ACTIVITY MONITOR
# ============================================================================

print_info "Configuring Activity Monitor..."

run_cmd defaults write com.apple.ActivityMonitor OpenMainWindow -bool true
run_cmd defaults write com.apple.ActivityMonitor ShowCategory -int 0
run_cmd defaults write com.apple.ActivityMonitor SortColumn -string "CPUUsage"
run_cmd defaults write com.apple.ActivityMonitor SortDirection -int 0
print_success "Configured Activity Monitor defaults"

# ============================================================================
# RESTART AFFECTED APPLICATIONS
# ============================================================================

print_info "Restarting affected applications..."

for app in "Activity Monitor" "Dock" "Finder" "SystemUIServer" "Terminal"; do
    if [ "$DRY_RUN" -eq 1 ]; then
        print_info "[dry-run] Would restart $app"
    else
        killall "${app}" >/dev/null 2>&1 || true
    fi
done

print_success "Done. Some changes require a logout or restart to take effect."
