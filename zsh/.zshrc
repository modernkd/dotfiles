# ============================================================================
# CRACKED TERMINAL SETUP - .zshrc
# ============================================================================

export ZSH="$HOME/.oh-my-zsh"

# ============================================================================
# OH MY ZSH CONFIGURATION
# ============================================================================

ZSH_THEME=""

plugins=(
  git
  colored-man-pages
  extract
  web-search
  fzf-tab
  zsh-autosuggestions
  zsh-syntax-highlighting
)

if [ -f "$ZSH/oh-my-zsh.sh" ]; then
  source "$ZSH/oh-my-zsh.sh"
fi

# ============================================================================
# ENVIRONMENT VARIABLES
# ============================================================================

if [ -x /opt/homebrew/bin/brew ]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

export EDITOR="code --wait"
export VISUAL="code --wait"
export GIT_EDITOR="$HOME/.local/bin/git-continue-editor"
export GIT_MERGE_AUTOEDIT="no"
export GIT_FALLBACK_EDITOR="nano"

export LANG=en_US.UTF-8
export LC_ALL=en_US.UTF-8
export NODE_OPTIONS="--max-old-space-size=8192"
export HOMEBREW_NO_ANALYTICS=1
export HOMEBREW_NO_ENV_HINTS=1
export LESS="-R"
export BAT_THEME="ansi"
export CODEX_HOME="$HOME/.codex"

if [ -t 0 ] && command -v tty >/dev/null 2>&1; then
  export GPG_TTY="$(tty)"
fi

export HISTSIZE=50000
export SAVEHIST=50000
export HISTFILE="$HOME/.zsh_history"

# ============================================================================
# PATH
# ============================================================================

typeset -U path PATH
path=(
  "$HOME/.local/bin"
  "/opt/homebrew/sbin"
  "$HOME/bin"
  "${path[@]}"
)
[ -d "/usr/local/texlive/2025basic/bin/universal-darwin" ] && path+=("/usr/local/texlive/2025basic/bin/universal-darwin")

export PNPM_HOME="$HOME/Library/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME:"*) ;;
  *) path=("$PNPM_HOME" "${path[@]}") ;;
esac

if [ -s "$HOME/.bun/_bun" ]; then
  source "$HOME/.bun/_bun"
fi
export BUN_INSTALL="$HOME/.bun"
path=("$BUN_INSTALL/bin" "${path[@]}")

# ============================================================================
# TOOL INITIALIZATIONS
# ============================================================================

if command -v starship >/dev/null 2>&1; then
  eval "$(starship init zsh)"
fi

if command -v zoxide >/dev/null 2>&1; then
  eval "$(zoxide init zsh --cmd cd)"
fi

[ -f "$HOME/.fzf.zsh" ] && source "$HOME/.fzf.zsh"

export FZF_DEFAULT_COMMAND='rg --files --hidden --follow --glob "!.git/*" --glob "!node_modules/*" --glob "!.next/*" --glob "!dist/*"'
export FZF_DEFAULT_OPTS='
  --height 60%
  --layout=reverse
  --border rounded
  --preview-window=right:60%:wrap
  --bind=ctrl-d:preview-page-down
  --bind=ctrl-u:preview-page-up
  --color=bg+:#363a4f,bg:#24273a,spinner:#f4dbd6,hl:#ed8796
  --color=fg:#cad3f5,header:#ed8796,info:#c6a0f6,pointer:#f4dbd6
  --color=marker:#f4dbd6,fg+:#cad3f5,prompt:#c6a0f6,hl+:#ed8796
'

export FZF_CTRL_T_OPTS="
  --preview 'bat --style=numbers --color=always --line-range :500 {} 2>/dev/null || cat {}'
  --bind 'ctrl-/:change-preview-window(down|hidden|)'
"

export FZF_CTRL_R_OPTS="
  --preview 'echo {}'
  --preview-window up:3:hidden:wrap
  --bind 'ctrl-/:toggle-preview'
  --bind 'ctrl-y:execute-silent(echo -n {2..} | pbcopy)+abort'
  --color header:italic
  --header 'Press CTRL-Y to copy command to clipboard'
"

export FZF_ALT_C_OPTS="
  --preview 'eza --tree --color=always --icons {} | head -200'
"

# ============================================================================
# LOCAL CONFIG
# ============================================================================

[ -f "$HOME/.zsh/aliases.zsh" ] && source "$HOME/.zsh/aliases.zsh"
[ -f "$HOME/.zsh/functions.zsh" ] && source "$HOME/.zsh/functions.zsh"
[ -f "$HOME/.zsh/dev.zsh" ] && source "$HOME/.zsh/dev.zsh"
[ -f "$HOME/.zsh/cloudflare-accounts.zsh" ] && source "$HOME/.zsh/cloudflare-accounts.zsh"
[ -f "$HOME/.zsh/local.zsh" ] && source "$HOME/.zsh/local.zsh"

# ============================================================================
# FZF-TAB CONFIGURATION
# ============================================================================

zstyle ':completion:*:git-checkout:*' sort false
zstyle ':completion:*:descriptions' format '[%d]'
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
zstyle ':fzf-tab:complete:cd:*' fzf-preview 'eza -1 --color=always --icons $realpath'
zstyle ':fzf-tab:complete:*:*' fzf-preview 'bat --color=always --style=numbers --line-range=:500 $realpath 2>/dev/null || eza -la --icons $realpath 2>/dev/null || echo $realpath'
zstyle ':fzf-tab:*' switch-group ',' '.'
zstyle ':fzf-tab:*' fzf-command ftb-tmux-popup

# ============================================================================
# ZSH OPTIONS
# ============================================================================

setopt EXTENDED_HISTORY
setopt HIST_EXPIRE_DUPS_FIRST
setopt HIST_FIND_NO_DUPS
setopt HIST_IGNORE_ALL_DUPS
setopt HIST_IGNORE_DUPS
setopt HIST_IGNORE_SPACE
setopt HIST_REDUCE_BLANKS
setopt HIST_SAVE_NO_DUPS
setopt SHARE_HISTORY

setopt AUTO_CD
setopt AUTO_PUSHD
setopt PUSHD_IGNORE_DUPS
setopt PUSHD_SILENT

setopt COMPLETE_IN_WORD
setopt ALWAYS_TO_END
setopt AUTO_MENU
setopt AUTO_LIST
setopt AUTO_PARAM_SLASH

setopt INTERACTIVE_COMMENTS
setopt NO_BEEP

# ============================================================================
# AUTOSUGGESTIONS
# ============================================================================

ZSH_AUTOSUGGEST_STRATEGY=(history completion)
ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=20
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE="fg=#6e738d"

# ============================================================================
# NODE.JS VERSION MANAGERS (mise / fnm / nvm)
# ============================================================================

if command -v mise >/dev/null 2>&1; then
  eval "$(mise activate zsh)"
fi

if command -v fnm >/dev/null 2>&1 && [ ! -s "$HOME/.nvm/nvm.sh" ]; then
  eval "$(fnm env --use-on-cd --shell zsh)"
fi

export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && source "$NVM_DIR/nvm.sh"
[ -s "$NVM_DIR/bash_completion" ] && source "$NVM_DIR/bash_completion"

autoload -U add-zsh-hook 2>/dev/null || true
_nvm_auto_use() {
  if ! command -v nvm_find_nvmrc >/dev/null 2>&1; then
    return
  fi

  local nvmrc_path
  nvmrc_path="$(nvm_find_nvmrc)"
  if [ -n "$nvmrc_path" ]; then
    local needed
    needed="$(command cat "$nvmrc_path")"
    if [ "$(nvm version)" != "$(nvm version "$needed")" ]; then
      nvm use --silent
    fi
  fi
}
add-zsh-hook chpwd _nvm_auto_use 2>/dev/null || true
_nvm_auto_use

# ============================================================================
# OPTIONAL LOCAL RUNTIMES
# ============================================================================

[ -f "$HOME/.vite-plus/env" ] && source "$HOME/.vite-plus/env"
path=("$HOME/.local/bin" "${path[@]}")
