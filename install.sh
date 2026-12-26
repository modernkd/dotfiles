#!/usr/bin/env bash

# ============================================================================
# DOTFILES INSTALLATION SCRIPT
# ============================================================================
# Idempotent macOS bootstrap for the 2026 AI-native terminal setup.
# Supports --dry-run and --check for safe, non-destructive verification.
# ============================================================================

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

DRY_RUN=0
CHECK_ONLY=0
ASSUME_YES=0
SKIP_BREW=0
SKIP_OMZ=0
SKIP_NODE=0
INSTALL_NODE=0
APPLY_MACOS="ask"
WITH_OPTIONAL=0
WITH_CASKS=0
BACKUP_TIMESTAMP="$(date +%Y%m%d_%H%M%S)"

usage() {
    cat <<EOF
Usage: ./install.sh [options]

Options:
  --dry-run         Print planned actions without making any changes
  --check           Run read-only environment and symlink checks (no changes)
  -y, --yes         Non-interactive mode (accept safe defaults, skip macOS unless --macos)
  --skip-brew       Skip Homebrew setup and package installation
  --skip-omz        Skip Oh My Zsh and plugin installation
  --skip-node       Skip Node.js version check and install guidance
  --install-node    Install Node.js target version via mise if missing
  --with-optional   Install optional Homebrew CLI packages
  --with-casks      Install recommended Homebrew cask apps (Ghostty, VS Code)
  --macos           Apply macOS defaults via scripts/macos.sh
  --no-macos        Skip macOS defaults prompt
  -h, --help        Show this help message
EOF
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --dry-run) DRY_RUN=1 ;;
        --check) CHECK_ONLY=1 ;;
        -y|--yes) ASSUME_YES=1 ;;
        --skip-brew) SKIP_BREW=1 ;;
        --skip-omz) SKIP_OMZ=1 ;;
        --skip-node) SKIP_NODE=1 ;;
        --install-node) INSTALL_NODE=1 ;;
        --with-optional) WITH_OPTIONAL=1 ;;
        --with-casks) WITH_CASKS=1 ;;
        --macos) APPLY_MACOS="yes" ;;
        --no-macos) APPLY_MACOS="no" ;;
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

if [ "$CHECK_ONLY" -eq 1 ]; then
    exec bash "$DOTFILES_DIR/scripts/check.sh"
fi

print_header() {
    printf '\n%b===========================================================%b\n' "$BLUE" "$NC"
    printf '%b%s%b\n' "$BLUE" "$1" "$NC"
    printf '%b===========================================================%b\n\n' "$BLUE" "$NC"
}

print_success() {
    printf '%b✓%b %s\n' "$GREEN" "$NC" "$1"
}

print_warning() {
    printf '%b⚠%b %s\n' "$YELLOW" "$NC" "$1"
}

print_error() {
    printf '%b✗%b %s\n' "$RED" "$NC" "$1" >&2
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

backup_file() {
    local file="$1"
    if [ -e "$file" ] && [ ! -L "$file" ]; then
        local backup="${file}.backup.${BACKUP_TIMESTAMP}"
        if [ "$DRY_RUN" -eq 1 ]; then
            print_info "[dry-run] Would back up $file to $backup"
        else
            mv "$file" "$backup"
            print_warning "Backed up existing $file to $backup"
        fi
    fi
}

create_symlink() {
    local source="$1"
    local target="$2"

    if [ ! -e "$source" ]; then
        print_error "Missing source file: $source"
        return 1
    fi

    if [ -L "$target" ]; then
        local current_link
        current_link="$(readlink "$target")"
        if [ "$current_link" = "$source" ]; then
            print_success "Symlink already exists: $target -> $source"
            return 0
        fi
        if [ "$DRY_RUN" -eq 1 ]; then
            print_info "[dry-run] Would replace symlink $target (currently -> $current_link)"
        else
            rm "$target"
            print_info "Removed old symlink: $target -> $current_link"
        fi
    fi

    backup_file "$target"
    run_cmd mkdir -p "$(dirname "$target")"
    run_cmd ln -s "$source" "$target"
    if [ "$DRY_RUN" -eq 1 ]; then
        print_info "[dry-run] Would link $target -> $source"
    else
        print_success "Created symlink: $target -> $source"
    fi
}

link_gitconfig() {
    local source="$DOTFILES_DIR/git/.gitconfig"
    local target="$HOME/.gitconfig"

    if [ -L "$target" ]; then
        local current_link
        current_link="$(readlink "$target")"
        if [ "$current_link" = "$source" ]; then
            print_success "Symlink already exists: $target -> $source"
            return 0
        fi
        print_warning "$target is a symlink to $current_link - not overwriting"
        return 0
    fi

    if [ -e "$target" ]; then
        print_warning "$target already exists - not overwriting (customize manually if needed)"
        return 0
    fi

    create_symlink "$source" "$target"
}

clone_zsh_plugin() {
    local name="$1"
    local repo_url="$2"
    local target_dir="$ZSH_CUSTOM/plugins/$name"

    if [ -d "$target_dir" ]; then
        print_success "$name already installed"
    elif [ "$DRY_RUN" -eq 1 ]; then
        print_info "[dry-run] Would clone $repo_url into $target_dir"
    else
        print_info "Installing $name..."
        git clone --depth 1 "$repo_url" "$target_dir"
        print_success "$name installed"
    fi
}

if [ "$DRY_RUN" -eq 1 ]; then
    print_warning "Dry-run mode enabled: no files or packages will be modified"
fi

# ============================================================================
# SYSTEM CHECK
# ============================================================================

print_header "Checking System Requirements"

if [[ "${OSTYPE:-}" != darwin* ]]; then
    if [ "$DRY_RUN" -eq 1 ]; then
        print_warning "Not running on macOS (continuing because --dry-run is set)"
    else
        print_error "This script is designed for macOS only"
        exit 1
    fi
else
    print_success "Running on macOS"
fi

if [ "$SKIP_BREW" -eq 0 ] && [[ "${OSTYPE:-}" == darwin* ]]; then
    if ! xcode-select -p >/dev/null 2>&1; then
        if [ "$DRY_RUN" -eq 1 ]; then
            print_info "[dry-run] Would run: xcode-select --install"
        else
            print_info "Installing Xcode Command Line Tools..."
            xcode-select --install
            printf 'Wait for Xcode Command Line Tools to finish installing, then re-run ./install.sh.\n'
            exit 0
        fi
    else
        print_success "Xcode Command Line Tools installed"
    fi
fi

# ============================================================================
# HOMEBREW & PACKAGES
# ============================================================================

if [ "$SKIP_BREW" -eq 0 ]; then
    print_header "Setting Up Homebrew"

    if ! command -v brew >/dev/null 2>&1; then
        if [ "$DRY_RUN" -eq 1 ]; then
            print_info "[dry-run] Would install Homebrew"
        else
            print_info "Installing Homebrew..."
            /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
            if [ -x /opt/homebrew/bin/brew ]; then
                eval "$(/opt/homebrew/bin/brew shellenv)"
            elif [ -x /usr/local/bin/brew ]; then
                eval "$(/usr/local/bin/brew shellenv)"
            fi
            print_success "Homebrew installed"
        fi
    else
        print_success "Homebrew already installed"
    fi

    if command -v brew >/dev/null 2>&1; then
        print_info "Updating Homebrew..."
        run_cmd brew update
        print_success "Homebrew updated"
    fi

    print_header "Installing Packages via Homebrew"

    brew_args=()
    [ "$DRY_RUN" -eq 1 ] && brew_args+=(--dry-run)
    [ "$ASSUME_YES" -eq 1 ] && brew_args+=(--yes)
    [ "$WITH_OPTIONAL" -eq 1 ] && brew_args+=(--with-optional)
    [ "$WITH_CASKS" -eq 1 ] && brew_args+=(--with-casks)
    [ "$SKIP_NODE" -eq 1 ] && brew_args+=(--skip-node)
    [ "$INSTALL_NODE" -eq 1 ] && brew_args+=(--install-node)

    if [ -f "$DOTFILES_DIR/scripts/brew.sh" ]; then
        bash "$DOTFILES_DIR/scripts/brew.sh" "${brew_args[@]}"
    else
        print_error "scripts/brew.sh not found"
        exit 1
    fi
else
    print_header "Homebrew Skipped (--skip-brew)"
fi

# ============================================================================
# OH MY ZSH & PLUGINS
# ============================================================================

if [ "$SKIP_OMZ" -eq 0 ]; then
    print_header "Setting Up Oh My Zsh"

    if [ -d "$HOME/.oh-my-zsh" ]; then
        print_success "Oh My Zsh already installed"
    elif [ "$DRY_RUN" -eq 1 ]; then
        print_info "[dry-run] Would install Oh My Zsh into $HOME/.oh-my-zsh"
    else
        print_info "Installing Oh My Zsh..."
        RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
        print_success "Oh My Zsh installed"
    fi

    print_header "Installing Zsh Plugins"

    ZSH_CUSTOM="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"
    clone_zsh_plugin "zsh-autosuggestions" "https://github.com/zsh-users/zsh-autosuggestions"
    clone_zsh_plugin "zsh-syntax-highlighting" "https://github.com/zsh-users/zsh-syntax-highlighting"
    clone_zsh_plugin "fzf-tab" "https://github.com/Aloxaf/fzf-tab"
else
    print_header "Oh My Zsh Skipped (--skip-omz)"
fi

# ============================================================================
# CREATE SYMLINKS
# ============================================================================

print_header "Creating Symlinks"

create_symlink "$DOTFILES_DIR/zsh/.zshrc" "$HOME/.zshrc"
create_symlink "$DOTFILES_DIR/zsh/aliases.zsh" "$HOME/.zsh/aliases.zsh"
create_symlink "$DOTFILES_DIR/zsh/functions.zsh" "$HOME/.zsh/functions.zsh"
create_symlink "$DOTFILES_DIR/zsh/dev.zsh" "$HOME/.zsh/dev.zsh"
create_symlink "$DOTFILES_DIR/zsh/cloudflare-accounts.zsh" "$HOME/.zsh/cloudflare-accounts.zsh"
create_symlink "$DOTFILES_DIR/starship/starship.toml" "$HOME/.config/starship.toml"
create_symlink "$DOTFILES_DIR/tmux/.tmux.conf" "$HOME/.tmux.conf"
link_gitconfig

if [ -f "$DOTFILES_DIR/bin/git-continue-editor" ]; then
    run_cmd chmod +x "$DOTFILES_DIR/bin/git-continue-editor"
fi
create_symlink "$DOTFILES_DIR/bin/git-continue-editor" "$HOME/.local/bin/git-continue-editor"
create_symlink "$DOTFILES_DIR/ghostty/config" "$HOME/.config/ghostty/config"
create_symlink "$DOTFILES_DIR/lazygit/config.yml" "$HOME/.config/lazygit/config.yml"

# ============================================================================
# MACOS SETTINGS (optional)
# ============================================================================

if [ -f "$DOTFILES_DIR/scripts/macos.sh" ]; then
    should_apply_macos=0
    if [ "$APPLY_MACOS" = "yes" ]; then
        should_apply_macos=1
    elif [ "$APPLY_MACOS" = "ask" ] && [ "$ASSUME_YES" -eq 0 ] && [ "$DRY_RUN" -eq 0 ]; then
        read -r -p "Do you want to apply macOS settings? (y/n) " -n 1 REPLY
        printf '\n'
        if [[ "$REPLY" =~ ^[Yy]$ ]]; then
            should_apply_macos=1
        fi
    fi

    if [ "$should_apply_macos" -eq 1 ]; then
        print_header "Applying macOS Settings"
        macos_args=()
        [ "$DRY_RUN" -eq 1 ] && macos_args+=(--dry-run)
        bash "$DOTFILES_DIR/scripts/macos.sh" "${macos_args[@]}"
    fi
fi

# ============================================================================
# FINAL STEPS
# ============================================================================

if [ "$DRY_RUN" -eq 1 ]; then
    print_header "Dry Run Complete"
    printf 'No files, symlinks, or packages were modified.\n'
    exit 0
fi

print_header "Installation Complete"

printf '%bYour terminal setup is ready.%b\n\n' "$GREEN" "$NC"
cat <<EOF
Next steps:
  1. Set your terminal font to 'JetBrainsMono Nerd Font' (Ghostty picks it up automatically)
  2. Restart your terminal or run: source ~/.zshrc
  3. Set your git identity if you have not already:
     git config --global user.name "Your Name"
     git config --global user.email "your@email.com"
  4. Put machine-local or private repo helpers in ~/.zsh/local.zsh (untracked)
  5. Run ./install.sh --check to verify tools, Node 24.22.1, and optional AI CLIs

Quick commands:
  lg             Open lazygit
  lgw <branch>   Create a worktree and open it in lazygit
  cw <branch>    Jump to a worktree directory
  lw             List git worktrees
  fcd            Fuzzy-jump to a directory (keeps 'fd' CLI unshadowed)
EOF
