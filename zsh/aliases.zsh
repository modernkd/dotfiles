# ============================================================================
# ALIASES - FILE OPERATIONS
# ============================================================================

alias ls='eza --icons --group-directories-first'
alias ll='eza -la --icons --group-directories-first --git'
alias la='eza -a --icons --group-directories-first'
alias l='eza -l --icons --group-directories-first --git'
alias lt='eza --tree --level=2 --icons --group-directories-first'
alias lta='eza --tree --level=3 --icons --group-directories-first -a'
alias ltg='eza --tree --level=2 --icons --group-directories-first --git-ignore'

alias cat='bat --paging=never'
alias catp='bat --plain'
alias catl='bat'

alias grep='rg'
alias rgi='rg -i'
alias rgf='rg --files-with-matches'
alias rgh='rg --hidden'

# ============================================================================
# ALIASES - GIT
# ============================================================================

alias gs='git status'
alias ga='git add'
alias gc='git commit'
alias gcm='git commit -m'
alias gcan='git commit --amend --no-edit'
alias gp='git push'
alias gpf='git push --force-with-lease'
alias gpl='git pull'
alias gco='git checkout'
alias gcb='git checkout -b'
alias gd='git diff'
alias gds='git diff --staged'
alias gl='git log --oneline --graph --decorate -20'
alias gla='git log --oneline --graph --decorate --all'
alias gb='git branch'
alias gba='git branch -a'
alias gst='git stash'
alias gstp='git stash pop'
alias gf='git fetch --all --prune'
alias grb='git rebase'
alias grbi='git rebase -i'
alias grbc='git rebase --continue'
alias grba='git rebase --abort'
alias gcp='git cherry-pick'
alias gcpc='git cherry-pick --continue'
alias gcpa='git cherry-pick --abort'
alias grs='git reset'
alias grsh='git reset --hard'

alias lg='lazygit'
alias lgt='lazygit --worktree'

# ============================================================================
# ALIASES - NAVIGATION
# ============================================================================

alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'
alias .....='cd ../../../..'
alias ~='cd ~'
alias back='cd -'

alias c='cd ~/code'
alias docs='cd ~/Documents'
alias dl='cd ~/Downloads'
alias dt='cd ~/Desktop'

# ============================================================================
# ALIASES - SYSTEM
# ============================================================================

alias reload='source ~/.zshrc && echo "✓ zshrc reloaded"'
alias zshconfig='$EDITOR ~/.zshrc'
alias starconfig='$EDITOR ~/.config/starship.toml'
alias tmuxconfig='$EDITOR ~/.tmux.conf'

alias df='df -h'
alias du='du -h'
alias dud='du -d 1 -h'
alias duf='du -sh *'

alias psg='ps aux | rg'
alias top='top -o cpu'

alias ip='curl -s ifconfig.me && echo'
alias localip='ipconfig getifaddr en0'
alias ports='lsof -i -P -n | grep LISTEN'

alias pbp='pbpaste'
alias pbc='pbcopy'

# ============================================================================
# ALIASES - DEVELOPMENT
# ============================================================================

alias ni='npm install'
alias nid='npm install --save-dev'
alias nig='npm install -g'
alias nr='npm run'
alias nrs='npm run start'
alias nrd='npm run dev'
alias nrb='npm run build'
alias nrt='npm run test'
alias nrl='npm run lint'

alias qmd='$HOME/.local/bin/qmd'

alias pn='pnpm'
alias pni='pnpm install'
alias pna='pnpm add'
alias pnad='pnpm add -D'
alias pnr='pnpm run'
alias pnrd='pnpm run dev'
alias pnrb='pnpm run build'

alias vpd='vp dev'
alias vpb='vp build'
alias vpc='vp check'
alias vpt='vp test'

alias py='python3'
alias pip='pip3'
alias venv='python3 -m venv'
alias activate='source venv/bin/activate'

alias d='docker'
alias dc='docker compose'
alias dcu='docker compose up'
alias dcd='docker compose down'
alias dcr='docker compose restart'
alias dps='docker ps'
alias dpsa='docker ps -a'
alias dimg='docker images'
alias dprune='docker system prune -af'

# ============================================================================
# ALIASES - TMUX
# ============================================================================

alias t='tmux'
alias ta='tmux attach -t'
alias tn='tmux new -s'
alias tl='tmux list-sessions'
alias tk='tmux kill-session -t'
alias tka='tmux kill-server'

# ============================================================================
# ALIASES - MISC
# ============================================================================

alias claude-mem='bun "$HOME/.claude/plugins/marketplaces/thedotmack/plugin/scripts/worker-service.cjs"'
alias reminders='~/Obsidian/scripts/.venv/bin/python ~/Obsidian/scripts/reminders-view.py'
