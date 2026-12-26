#!/usr/bin/env bash

# ============================================================================
# DOTFILES UNINSTALLATION SCRIPT
# ============================================================================
# Removes dotfiles symlinks and optionally restores backups or removes extras.
# Safe by default: keeps Homebrew packages, Oh My Zsh, and plugins unless
# explicitly requested.
# ============================================================================

set -euo pipefail

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

DRY_RUN=0
ASSUME_YES=0
RESTORE_BACKUPS="ask"
REMOVE_PLUGINS="ask"
REMOVE_OMZ="ask"
REMOVE_PACKAGES="ask"

usage() {
    cat <<EOF
Usage: ./uninstall.sh [options]

Options:
  --dry-run          Print planned actions without making any changes
  -y, --yes          Non-interactive mode (removes symlinks, restores backups, keeps packages/OMZ)
  --no-restore       Do not restore *.backup.* files when removing symlinks
  --remove-plugins   Remove Oh My Zsh custom plugins installed by this repo
  --remove-omz       Remove ~/.oh-my-zsh
  --remove-packages  Uninstall core Homebrew packages installed by this repo
  --keep-packages    Keep Homebrew packages without prompting
  -h, --help         Show this help message
EOF
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --dry-run) DRY_RUN=1 ;;
        -y|--yes)
            ASSUME_YES=1
            [ "$RESTORE_BACKUPS" = "ask" ] && RESTORE_BACKUPS="yes"
            [ "$REMOVE_PLUGINS" = "ask" ] && REMOVE_PLUGINS="no"
            [ "$REMOVE_OMZ" = "ask" ] && REMOVE_OMZ="no"
            [ "$REMOVE_PACKAGES" = "ask" ] && REMOVE_PACKAGES="no"
            ;;
        --no-restore) RESTORE_BACKUPS="no" ;;
        --remove-plugins) REMOVE_PLUGINS="yes" ;;
        --remove-omz) REMOVE_OMZ="yes" ;;
        --remove-packages) REMOVE_PACKAGES="yes" ;;
        --keep-packages) REMOVE_PACKAGES="no" ;;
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

print_info() {
    printf '%bℹ%b %s\n' "$BLUE" "$NC" "$1"
}

find_latest_backup() {
    local target="$1"
    local latest=""
    local candidate
    for candidate in "${target}.backup."*; do
        [ -e "$candidate" ] || continue
        if [ -z "$latest" ] || [ "$candidate" -nt "$latest" ]; then
            latest="$candidate"
        fi
    done
    printf '%s' "$latest"
}

remove_symlink() {
    local target="$1"
    local source="$2"

    if [ -L "$target" ]; then
        local current_link
        current_link="$(readlink "$target")"
        if [ "$current_link" = "$source" ]; then
            if [ "$DRY_RUN" -eq 1 ]; then
                print_info "[dry-run] Would remove symlink: $target"
            else
                rm "$target"
                print_success "Removed symlink: $target"
            fi

            local latest_backup
            latest_backup="$(find_latest_backup "$target")"
            if [ -n "$latest_backup" ]; then
                local do_restore=0
                if [ "$RESTORE_BACKUPS" = "yes" ]; then
                    do_restore=1
                elif [ "$RESTORE_BACKUPS" = "ask" ] && [ "$DRY_RUN" -eq 0 ]; then
                    read -r -p "  Restore backup $latest_backup? (y/n) " -n 1 REPLY
                    printf '\n'
                    [[ "$REPLY" =~ ^[Yy]$ ]] && do_restore=1
                fi

                if [ "$do_restore" -eq 1 ]; then
                    if [ "$DRY_RUN" -eq 1 ]; then
                        print_info "[dry-run] Would restore backup $latest_backup -> $target"
                    else
                        mv "$latest_backup" "$target"
                        print_success "Restored backup to $target"
                    fi
                fi
            fi
        else
            print_warning "Symlink $target points elsewhere ($current_link), skipping"
        fi
    elif [ -e "$target" ]; then
        print_warning "$target is not a symlink, skipping"
    else
        print_info "$target does not exist, skipping"
    fi
}

ask_yes_no() {
    local mode="$1"
    local prompt="$2"
    if [ "$mode" = "yes" ]; then
        return 0
    fi
    if [ "$mode" = "no" ] || [ "$ASSUME_YES" -eq 1 ] || [ "$DRY_RUN" -eq 1 ]; then
        return 1
    fi
    read -r -p "$prompt (y/n) " -n 1 REPLY
    printf '\n'
    [[ "$REPLY" =~ ^[Yy]$ ]]
}

# ============================================================================
# CONFIRMATION
# ============================================================================

print_header "Dotfiles Uninstallation"

if [ "$DRY_RUN" -eq 1 ]; then
    print_warning "Dry-run mode enabled: no files or packages will be modified"
fi

if [ "$ASSUME_YES" -eq 0 ] && [ "$DRY_RUN" -eq 0 ]; then
    printf '%bThis script will:%b\n' "$YELLOW" "$NC"
    printf '  1. Remove symlinks pointing to %s\n' "$DOTFILES_DIR"
    printf '  2. Optionally restore backup files\n'
    printf '  3. Optionally remove plugins, Oh My Zsh, or Homebrew packages\n\n'
    read -r -p "Are you sure you want to continue? (y/n) " -n 1 REPLY
    printf '\n'
    if [[ ! "$REPLY" =~ ^[Yy]$ ]]; then
        printf 'Uninstallation cancelled.\n'
        exit 0
    fi
fi

# ============================================================================
# REMOVE SYMLINKS
# ============================================================================

print_header "Removing Symlinks"

remove_symlink "$HOME/.zshrc" "$DOTFILES_DIR/zsh/.zshrc"
remove_symlink "$HOME/.zsh/aliases.zsh" "$DOTFILES_DIR/zsh/aliases.zsh"
remove_symlink "$HOME/.zsh/functions.zsh" "$DOTFILES_DIR/zsh/functions.zsh"
remove_symlink "$HOME/.zsh/dev.zsh" "$DOTFILES_DIR/zsh/dev.zsh"
remove_symlink "$HOME/.zsh/cloudflare-accounts.zsh" "$DOTFILES_DIR/zsh/cloudflare-accounts.zsh"
remove_symlink "$HOME/.config/starship.toml" "$DOTFILES_DIR/starship/starship.toml"
remove_symlink "$HOME/.tmux.conf" "$DOTFILES_DIR/tmux/.tmux.conf"
remove_symlink "$HOME/.gitconfig" "$DOTFILES_DIR/git/.gitconfig"
remove_symlink "$HOME/.local/bin/git-continue-editor" "$DOTFILES_DIR/bin/git-continue-editor"
remove_symlink "$HOME/.config/ghostty/config" "$DOTFILES_DIR/ghostty/config"
remove_symlink "$HOME/.config/lazygit/config.yml" "$DOTFILES_DIR/lazygit/config.yml"

if [ -d "$HOME/.zsh" ] && [ "$DRY_RUN" -eq 0 ]; then
    rmdir "$HOME/.zsh" 2>/dev/null || true
fi

# ============================================================================
# REMOVE ZSH PLUGINS (optional)
# ============================================================================

print_header "Zsh Plugins"

if ask_yes_no "$REMOVE_PLUGINS" "Remove zsh plugins (zsh-autosuggestions, zsh-syntax-highlighting, fzf-tab)?"; then
    ZSH_CUSTOM="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"
    for plugin in zsh-autosuggestions zsh-syntax-highlighting fzf-tab; do
        if [ -d "$ZSH_CUSTOM/plugins/$plugin" ]; then
            if [ "$DRY_RUN" -eq 1 ]; then
                print_info "[dry-run] Would remove $ZSH_CUSTOM/plugins/$plugin"
            else
                rm -rf "${ZSH_CUSTOM:?}/plugins/$plugin"
                print_success "Removed $plugin"
            fi
        fi
    done
else
    print_info "Keeping zsh plugins"
fi

# ============================================================================
# REMOVE OH MY ZSH (optional)
# ============================================================================

print_header "Oh My Zsh"

if ask_yes_no "$REMOVE_OMZ" "Remove Oh My Zsh?"; then
    if [ -d "$HOME/.oh-my-zsh" ]; then
        if [ "$DRY_RUN" -eq 1 ]; then
            print_info "[dry-run] Would remove $HOME/.oh-my-zsh"
        else
            rm -rf "$HOME/.oh-my-zsh"
            print_success "Removed Oh My Zsh"
        fi
    else
        print_info "Oh My Zsh not found"
    fi
else
    print_info "Keeping Oh My Zsh"
fi

# ============================================================================
# REMOVE HOMEBREW PACKAGES (optional)
# ============================================================================

print_header "Homebrew Packages"

if ask_yes_no "$REMOVE_PACKAGES" "Remove installed core Homebrew packages?"; then
    PACKAGES=(
        gh
        jq
        ripgrep
        fd
        fzf
        bat
        eza
        zoxide
        starship
        tmux
        lazygit
        mise
        pnpm
        bun
    )

    for package in "${PACKAGES[@]}"; do
        if command -v brew >/dev/null 2>&1 && brew list "$package" >/dev/null 2>&1; then
            if [ "$DRY_RUN" -eq 1 ]; then
                print_info "[dry-run] Would uninstall $package"
            else
                brew uninstall "$package"
                print_success "Uninstalled $package"
            fi
        else
            print_info "$package not installed"
        fi
    done
else
    print_info "Keeping Homebrew packages"
fi

# ============================================================================
# CLEANUP FZF
# ============================================================================

if [ -f "$HOME/.fzf.zsh" ] && [ "$ASSUME_YES" -eq 0 ] && [ "$DRY_RUN" -eq 0 ]; then
    read -r -p "Remove fzf configuration (~/.fzf.zsh)? (y/n) " -n 1 REPLY
    printf '\n'
    if [[ "$REPLY" =~ ^[Yy]$ ]]; then
        rm -f "$HOME/.fzf.zsh" "$HOME/.fzf.bash"
        print_success "Removed fzf configuration files"
    fi
fi

# ============================================================================
# DONE
# ============================================================================

if [ "$DRY_RUN" -eq 1 ]; then
    print_header "Dry Run Complete"
    printf 'No files, symlinks, or packages were modified.\n'
    exit 0
fi

print_header "Uninstallation Complete"
printf '%bDotfiles symlinks have been removed.%b\n\n' "$GREEN" "$NC"
printf 'The dotfiles repository at %s has NOT been deleted.\n' "$DOTFILES_DIR"
