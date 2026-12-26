#!/usr/bin/env bash

# ============================================================================
# READ-ONLY ENVIRONMENT & SYMLINK CHECK
# ============================================================================
# Verifies dotfiles symlinks, core CLI tools, Node 24.22.1 alignment, and
# optional 2026 AI-native Mac tools without modifying anything.
# ============================================================================

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TARGET_NODE_VERSION="${TARGET_NODE_VERSION:-24.22.1}"
ERRORS=0

print_section() {
    printf '\n%b== %s ==%b\n' "$BLUE" "$1" "$NC"
}

ok() {
    printf '  %b✓%b %s\n' "$GREEN" "$NC" "$1"
}

warn() {
    printf '  %b⚠%b %s\n' "$YELLOW" "$NC" "$1"
}

fail() {
    printf '  %b✗%b %s\n' "$RED" "$NC" "$1"
    ERRORS=$((ERRORS + 1))
}

check_symlink() {
    local source="$1"
    local target="$2"
    local optional="${3:-required}"

    if [ -L "$target" ]; then
        local current
        current="$(readlink "$target")"
        if [ "$current" = "$source" ]; then
            ok "$target -> $source"
        elif [ "$optional" = "optional" ]; then
            warn "$target points to $current (expected $source)"
        else
            fail "$target points to $current (expected $source)"
        fi
    elif [ -e "$target" ]; then
        if [ "$optional" = "optional" ]; then
            warn "$target exists as a regular file (kept untouched)"
        else
            warn "$target exists as a regular file (not symlinked)"
        fi
    else
        warn "$target is not linked yet"
    fi
}

check_cmd() {
    local cmd="$1"
    local label="${2:-$cmd}"
    local required="${3:-optional}"

    if command -v "$cmd" >/dev/null 2>&1; then
        ok "$label ($(command -v "$cmd"))"
    elif [ "$required" = "required" ]; then
        warn "$label missing (required for full setup)"
    else
        printf '  - %s (optional, not installed)\n' "$label"
    fi
}

check_app() {
    local name="$1"
    shift
    local path
    for path in "$@"; do
        if [ -d "$path" ]; then
            ok "$name ($path)"
            return 0
        fi
    done
    printf '  - %s (optional, not installed)\n' "$name"
}

print_section "Dotfiles Symlinks"
check_symlink "$DOTFILES_DIR/zsh/.zshrc" "$HOME/.zshrc"
check_symlink "$DOTFILES_DIR/zsh/aliases.zsh" "$HOME/.zsh/aliases.zsh"
check_symlink "$DOTFILES_DIR/zsh/functions.zsh" "$HOME/.zsh/functions.zsh"
check_symlink "$DOTFILES_DIR/zsh/dev.zsh" "$HOME/.zsh/dev.zsh"
check_symlink "$DOTFILES_DIR/zsh/cloudflare-accounts.zsh" "$HOME/.zsh/cloudflare-accounts.zsh"
check_symlink "$DOTFILES_DIR/starship/starship.toml" "$HOME/.config/starship.toml"
check_symlink "$DOTFILES_DIR/tmux/.tmux.conf" "$HOME/.tmux.conf"
check_symlink "$DOTFILES_DIR/git/.gitconfig" "$HOME/.gitconfig" optional
check_symlink "$DOTFILES_DIR/bin/git-continue-editor" "$HOME/.local/bin/git-continue-editor"
check_symlink "$DOTFILES_DIR/ghostty/config" "$HOME/.config/ghostty/config"
check_symlink "$DOTFILES_DIR/lazygit/config.yml" "$HOME/.config/lazygit/config.yml"

print_section "Core CLI Tools"
for tool in git gh jq rg fd fzf bat eza zoxide starship tmux lazygit mise; do
    check_cmd "$tool" "$tool" required
done

print_section "JS / TS Toolchain (target Node v${TARGET_NODE_VERSION})"
if command -v node >/dev/null 2>&1; then
    node_version="$(node -v 2>/dev/null || printf 'unknown')"
    if [ "$node_version" = "v${TARGET_NODE_VERSION}" ]; then
        ok "node $node_version (matches target v${TARGET_NODE_VERSION})"
    else
        warn "node $node_version (target is v${TARGET_NODE_VERSION}; align via mise/fnm/nvm)"
    fi
else
    warn "node not found on PATH (target v${TARGET_NODE_VERSION})"
fi

check_cmd mise "mise (version manager)" optional
check_cmd fnm "fnm (version manager)" optional
if [ -s "$HOME/.nvm/nvm.sh" ]; then
    ok "nvm ($HOME/.nvm/nvm.sh)"
else
    printf '  - nvm (optional, not installed)\n'
fi
check_cmd pnpm "pnpm" required
check_cmd bun "bun" required
check_cmd vp "vp (Vite+)" optional

print_section "Optional Terminal & AI-Native Tools"
check_app "Ghostty" "/Applications/Ghostty.app"
check_app "T3 Code" "/Applications/T3 Code.app" "/Applications/T3 Code (Beta).app"
check_app "Ardia" "/Applications/Ardia.app"
check_app "Visual Studio Code" "/Applications/Visual Studio Code.app"
check_cmd agy "agy (agent CLI)" optional
check_cmd ardia "ardia (browser CLI)" optional
check_cmd cua-driver "cua-driver (desktop automation CLI)" optional
check_cmd executor "executor (local tool runner CLI)" optional
check_cmd portless "portless (named .localhost dev proxy)" optional

if [ -d "$HOME/.agents/skills" ]; then
    skill_count="$(find "$HOME/.agents/skills" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | wc -l | tr -d ' ')"
    ok "$HOME/.agents/skills present ($skill_count skill directories)"
else
    printf '  - %s/.agents/skills (optional, not created)\n' "$HOME"
fi

if [ -f "$HOME/.zsh/local.zsh" ]; then
    ok "$HOME/.zsh/local.zsh present (machine-local overrides)"
else
    printf '  - %s/.zsh/local.zsh (optional, create for machine-local overrides)\n' "$HOME"
fi

if [ "$ERRORS" -gt 0 ]; then
    printf '\n%bCheck failed with %d symlink conflict(s).%b\n' "$RED" "$ERRORS" "$NC" >&2
    exit 1
fi

printf '\n%bCheck complete.%b\n' "$GREEN" "$NC"
