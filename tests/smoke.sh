#!/usr/bin/env bash

# ============================================================================
# DOTFILES SMOKE TESTS
# ============================================================================
# Runs static syntax/lint checks and a sandboxed install/check/uninstall cycle
# inside a temporary HOME directory without touching the real home directory.
# ============================================================================

set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SANDBOX_HOME="$(mktemp -d)"

cleanup() {
    rm -rf "$SANDBOX_HOME"
}
trap cleanup EXIT

BASH_FILES=(
    "$DOTFILES_DIR/install.sh"
    "$DOTFILES_DIR/uninstall.sh"
    "$DOTFILES_DIR/scripts/brew.sh"
    "$DOTFILES_DIR/scripts/check.sh"
    "$DOTFILES_DIR/scripts/macos.sh"
    "$DOTFILES_DIR/bin/git-continue-editor"
    "$DOTFILES_DIR/tests/smoke.sh"
)

ZSH_FILES=(
    "$DOTFILES_DIR/zsh/.zshrc"
    "$DOTFILES_DIR/zsh/aliases.zsh"
    "$DOTFILES_DIR/zsh/cloudflare-accounts.zsh"
    "$DOTFILES_DIR/zsh/dev.zsh"
    "$DOTFILES_DIR/zsh/functions.zsh"
)

printf '==> bash -n\n'
bash -n "${BASH_FILES[@]}"

printf '==> zsh -n\n'
zsh -n "${ZSH_FILES[@]}"

if command -v shellcheck >/dev/null 2>&1; then
    printf '==> shellcheck\n'
    shellcheck "${BASH_FILES[@]}"
else
    printf '==> shellcheck skipped (not installed)\n'
fi

if command -v starship >/dev/null 2>&1; then
    printf '==> starship config check\n'
    STARSHIP_CONFIG="$DOTFILES_DIR/starship/starship.toml" starship print-config >/dev/null
fi

if [ -x /Applications/Ghostty.app/Contents/MacOS/ghostty ]; then
    printf '==> ghostty config check\n'
    /Applications/Ghostty.app/Contents/MacOS/ghostty +validate-config --config-file="$DOTFILES_DIR/ghostty/config"
fi

printf '==> sandboxed install --dry-run\n'
HOME="$SANDBOX_HOME" bash "$DOTFILES_DIR/install.sh" --dry-run
if [ -e "$SANDBOX_HOME/.zshrc" ] || [ -e "$SANDBOX_HOME/.config" ] || [ -e "$SANDBOX_HOME/.local" ]; then
    printf 'FAIL: --dry-run modified sandbox HOME\n' >&2
    exit 1
fi

printf '==> sandboxed macos.sh --dry-run\n'
HOME="$SANDBOX_HOME" bash "$DOTFILES_DIR/scripts/macos.sh" --dry-run >/dev/null

printf '==> sandboxed install (1st run, creates backup)\n'
printf '# pre-existing zshrc\n' > "$SANDBOX_HOME/.zshrc"
HOME="$SANDBOX_HOME" bash "$DOTFILES_DIR/install.sh" --yes --skip-brew --skip-omz --skip-node --no-macos

printf '==> sandboxed install (2nd run, idempotent)\n'
HOME="$SANDBOX_HOME" bash "$DOTFILES_DIR/install.sh" --yes --skip-brew --skip-omz --skip-node --no-macos

backup_count="$(find "$SANDBOX_HOME" -maxdepth 1 -name '.zshrc.backup.*' | wc -l | tr -d ' ')"
if [ "$backup_count" -ne 1 ]; then
    printf 'FAIL: expected 1 backup after idempotent install, got %s\n' "$backup_count" >&2
    exit 1
fi

EXPECTED_LINKS=(
    ".zshrc:$DOTFILES_DIR/zsh/.zshrc"
    ".zsh/aliases.zsh:$DOTFILES_DIR/zsh/aliases.zsh"
    ".zsh/functions.zsh:$DOTFILES_DIR/zsh/functions.zsh"
    ".zsh/dev.zsh:$DOTFILES_DIR/zsh/dev.zsh"
    ".zsh/cloudflare-accounts.zsh:$DOTFILES_DIR/zsh/cloudflare-accounts.zsh"
    ".config/starship.toml:$DOTFILES_DIR/starship/starship.toml"
    ".tmux.conf:$DOTFILES_DIR/tmux/.tmux.conf"
    ".gitconfig:$DOTFILES_DIR/git/.gitconfig"
    ".local/bin/git-continue-editor:$DOTFILES_DIR/bin/git-continue-editor"
    ".config/ghostty/config:$DOTFILES_DIR/ghostty/config"
    ".config/lazygit/config.yml:$DOTFILES_DIR/lazygit/config.yml"
)

for entry in "${EXPECTED_LINKS[@]}"; do
    rel="${entry%%:*}"
    src="${entry#*:}"
    dst="$SANDBOX_HOME/$rel"
    if [ ! -L "$dst" ] || [ "$(readlink "$dst")" != "$src" ]; then
        printf 'FAIL: missing or wrong symlink %s\n' "$dst" >&2
        exit 1
    fi
done

printf '==> sandboxed install --check\n'
HOME="$SANDBOX_HOME" bash "$DOTFILES_DIR/install.sh" --check

printf '==> sandboxed zsh source test\n'
HOME="$SANDBOX_HOME" ZSH="$SANDBOX_HOME/.oh-my-zsh" zsh -f -c 'source "$HOME/.zshrc"'

printf '==> sandboxed uninstall --dry-run\n'
HOME="$SANDBOX_HOME" bash "$DOTFILES_DIR/uninstall.sh" --dry-run
if [ ! -L "$SANDBOX_HOME/.zshrc" ]; then
    printf 'FAIL: uninstall --dry-run removed .zshrc\n' >&2
    exit 1
fi

printf '==> sandboxed uninstall --yes\n'
HOME="$SANDBOX_HOME" bash "$DOTFILES_DIR/uninstall.sh" --yes

for entry in "${EXPECTED_LINKS[@]}"; do
    rel="${entry%%:*}"
    dst="$SANDBOX_HOME/$rel"
    if [ -L "$dst" ]; then
        printf 'FAIL: uninstall left symlink %s\n' "$dst" >&2
        exit 1
    fi
done

if [ ! -f "$SANDBOX_HOME/.zshrc" ] || [ -L "$SANDBOX_HOME/.zshrc" ]; then
    printf 'FAIL: uninstall did not restore backed up .zshrc\n' >&2
    exit 1
fi

printf '==> PASS: all smoke checks succeeded\n'
