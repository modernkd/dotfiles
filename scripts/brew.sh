#!/usr/bin/env bash

# ============================================================================
# HOMEBREW PACKAGE INSTALLATION
# ============================================================================
# Installs core CLI tools, Nerd Fonts, optional packages, and Node 24.22.1
# alignment guidance. Idempotent and safe with --dry-run.
# ============================================================================

set -euo pipefail

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

TARGET_NODE_VERSION="${TARGET_NODE_VERSION:-24.22.1}"
DRY_RUN=0
ASSUME_YES=0
WITH_OPTIONAL=0
WITH_CASKS=0
SKIP_NODE=0
INSTALL_NODE=0

usage() {
    cat <<EOF
Usage: ./scripts/brew.sh [options]

Options:
  --dry-run         Print planned installs without running brew or mise
  -y, --yes         Non-interactive mode
  --with-optional   Install optional CLI packages (htop, tldr, tree, wget, git-delta, shellcheck)
  --with-casks      Install recommended GUI apps (ghostty, visual-studio-code)
  --skip-node       Skip Node.js target version check
  --install-node    Install Node.js ${TARGET_NODE_VERSION} via mise if missing
  -h, --help        Show this help message
EOF
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --dry-run) DRY_RUN=1 ;;
        -y|--yes) ASSUME_YES=1 ;;
        --with-optional) WITH_OPTIONAL=1 ;;
        --with-casks) WITH_CASKS=1 ;;
        --skip-node) SKIP_NODE=1 ;;
        --install-node) INSTALL_NODE=1 ;;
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

print_warning() {
    printf '%b⚠%b %s\n' "$YELLOW" "$NC" "$1"
}

print_info() {
    printf '%bℹ%b %s\n' "$BLUE" "$NC" "$1"
}

brew_install_formula() {
    local package="$1"
    if brew list "$package" >/dev/null 2>&1; then
        print_success "$package already installed"
    elif [ "$DRY_RUN" -eq 1 ]; then
        print_info "[dry-run] Would run: brew install $package"
    else
        print_info "Installing $package..."
        brew install "$package"
        print_success "$package installed"
    fi
}

get_app_name() {
    case "$1" in
        iterm2) printf '%s' "iTerm.app" ;;
        ghostty) printf '%s' "Ghostty.app" ;;
        visual-studio-code) printf '%s' "Visual Studio Code.app" ;;
        *) printf '%s' "" ;;
    esac
}

is_app_installed() {
    local cask="$1"
    local app_name
    app_name="$(get_app_name "$cask")"

    if brew list --cask "$cask" >/dev/null 2>&1; then
        return 0
    fi
    if [ -n "$app_name" ] && [ -d "/Applications/$app_name" ]; then
        return 0
    fi
    return 1
}

brew_install_cask() {
    local cask="$1"
    if is_app_installed "$cask"; then
        print_success "$cask already installed"
    elif [ "$DRY_RUN" -eq 1 ]; then
        print_info "[dry-run] Would run: brew install --cask $cask"
    else
        print_info "Installing $cask..."
        brew install --cask "$cask"
        print_success "$cask installed"
    fi
}

should_prompt() {
    local flag="$1"
    local prompt="$2"
    if [ "$flag" -eq 1 ]; then
        return 0
    fi
    if [ "$ASSUME_YES" -eq 1 ] || [ "$DRY_RUN" -eq 1 ]; then
        return 1
    fi
    read -r -p "$prompt (y/n) " -n 1 REPLY
    printf '\n'
    [[ "$REPLY" =~ ^[Yy]$ ]]
}

# ============================================================================
# CLI TOOLS
# ============================================================================

print_info "Installing core CLI tools..."

PACKAGES=(
    gh            # GitHub CLI
    jq            # JSON processor
    ripgrep       # Fast grep alternative (rg)
    fd            # Fast find alternative
    fzf           # Fuzzy finder
    bat           # Syntax-highlighted cat
    eza           # Modern ls replacement
    zoxide        # Smarter cd command
    starship      # Cross-shell prompt
    tmux          # Terminal multiplexer
    lazygit       # Terminal UI for git
    mise          # Polyglot runtime version manager
    pnpm          # Fast, disk-space-efficient package manager
    bun           # JavaScript runtime, bundler, and test runner
)

OPTIONAL_PACKAGES=(
    htop          # Interactive process viewer
    tldr          # Simplified man pages
    tree          # Directory tree viewer
    wget          # File downloader
    git-delta     # Syntax-highlighting pager for git diffs
    shellcheck    # Static analysis for shell scripts
)

for package in "${PACKAGES[@]}"; do
    brew_install_formula "$package"
done

printf '\n'
if should_prompt "$WITH_OPTIONAL" "Install optional packages (htop, tldr, tree, wget, git-delta, shellcheck)?"; then
    for package in "${OPTIONAL_PACKAGES[@]}"; do
        brew_install_formula "$package"
    done
fi

# ============================================================================
# NODE.JS TARGET VERSION ALIGNMENT
# ============================================================================

if [ "$SKIP_NODE" -eq 0 ]; then
    printf '\n'
    print_info "Checking Node.js target version (v${TARGET_NODE_VERSION})..."
    current_node="$(node -v 2>/dev/null || printf '')"
    if [ "$current_node" = "v${TARGET_NODE_VERSION}" ]; then
        print_success "Node.js $current_node matches target"
    else
        print_warning "Active Node.js is '${current_node:-missing}', target is v${TARGET_NODE_VERSION}"
        if command -v mise >/dev/null 2>&1; then
            if should_prompt "$INSTALL_NODE" "Install and select Node.js ${TARGET_NODE_VERSION} globally via mise?"; then
                if [ "$DRY_RUN" -eq 1 ]; then
                    print_info "[dry-run] Would run: mise use -g node@${TARGET_NODE_VERSION}"
                else
                    mise use -g "node@${TARGET_NODE_VERSION}"
                    print_success "Configured node@${TARGET_NODE_VERSION} via mise"
                fi
            else
                print_info "Align manually with one of:"
                print_info "  mise use -g node@${TARGET_NODE_VERSION}"
                print_info "  fnm install ${TARGET_NODE_VERSION} && fnm default ${TARGET_NODE_VERSION}"
                print_info "  nvm install ${TARGET_NODE_VERSION} && nvm alias default ${TARGET_NODE_VERSION}"
            fi
        else
            print_info "Install mise, fnm, or nvm, then align to Node.js ${TARGET_NODE_VERSION}"
        fi
    fi
fi

# ============================================================================
# FONTS
# ============================================================================

printf '\n'
print_info "Installing fonts..."

FONTS=(
    font-jetbrains-mono-nerd-font
)

for font in "${FONTS[@]}"; do
    brew_install_cask "$font"
done

# ============================================================================
# FZF SETUP
# ============================================================================

printf '\n'
print_info "Configuring fzf..."

if command -v brew >/dev/null 2>&1; then
    fzf_install="$(brew --prefix)/opt/fzf/install"
    if [ -f "$fzf_install" ]; then
        if [ "$DRY_RUN" -eq 1 ]; then
            print_info "[dry-run] Would run: $fzf_install --key-bindings --completion --no-update-rc --no-bash --no-fish"
        else
            "$fzf_install" --key-bindings --completion --no-update-rc --no-bash --no-fish
            print_success "fzf key bindings and completion configured"
        fi
    else
        print_warning "fzf install script not found at $fzf_install"
    fi
fi

# ============================================================================
# OPTIONAL: GPS LOCATION FOR WEATHER
# ============================================================================

printf '\n'
if should_prompt 0 "Install CoreLocationCLI (enables GPS location for weather function)?"; then
    brew_install_cask "corelocationcli"
fi

# ============================================================================
# OPTIONAL: CASK APPLICATIONS
# ============================================================================

printf '\n'
if should_prompt "$WITH_CASKS" "Install recommended terminal apps (Ghostty, Visual Studio Code)?"; then
    CASKS=(
        ghostty
        visual-studio-code
    )
    for cask in "${CASKS[@]}"; do
        brew_install_cask "$cask"
    done
fi

# ============================================================================
# OPTIONAL TOOLCHAIN NOTES
# ============================================================================

printf '\n'
print_info "Optional tools (not auto-installed):"
print_info "  Vite+ (vp):    curl -fsSL https://vite.plus | bash"
print_info "  portless:      npm install -g portless"
print_info "  AI CLIs:       agy, ardia, cua-driver, executor, T3 Code (see README.md)"

# ============================================================================
# CLEANUP
# ============================================================================

if [ "$DRY_RUN" -eq 0 ]; then
    print_info "Cleaning up..."
    brew cleanup
    print_success "Homebrew cleanup complete"
fi

printf '\n'
print_success "Homebrew step complete."
