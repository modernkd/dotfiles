# ============================================================================
# GENERAL FUNCTIONS
# ============================================================================

killdev() {
  if [ -z "$1" ]; then
    echo "Usage: killdev <port>"
    return 1
  fi
  lsof -ti:"$1" | xargs kill -9 2>/dev/null && echo "✓ Killed processes on port $1" || echo "No process found on port $1"
}

startdev() {
  echo "Starting development server..."
  npm run dev
}

md2pdf() {
  if [ -z "$1" ]; then
    echo "Usage: md2pdf <input.md> [output.pdf]"
    return 1
  fi
  local input="$1"
  local output="${2:-${input%.md}.pdf}"
  pandoc "$input" -o "$output" && echo "✓ Created $output"
}

mkcd() {
  mkdir -p "$1" && cd "$1" || return
}

extract() {
  if [ ! -f "$1" ]; then
    echo "'$1' is not a valid file"
    return 1
  fi

  case "$1" in
    *.tar.bz2) tar xjf "$1" ;;
    *.tar.gz) tar xzf "$1" ;;
    *.bz2) bunzip2 "$1" ;;
    *.rar) unrar x "$1" ;;
    *.gz) gunzip "$1" ;;
    *.tar) tar xf "$1" ;;
    *.tbz2) tar xjf "$1" ;;
    *.tgz) tar xzf "$1" ;;
    *.zip) unzip "$1" ;;
    *.Z) uncompress "$1" ;;
    *.7z) 7z x "$1" ;;
    *) echo "'$1' cannot be extracted via extract()" ;;
  esac
}

fco() {
  local branches branch
  branches=$(git branch --all | grep -v HEAD) &&
    branch=$(echo "$branches" | fzf --height 40% --reverse) &&
    git checkout "$(echo "$branch" | sed 's/.* //' | sed 's#remotes/[^/]*/##')"
}

flog() {
  git log --oneline --graph --color=always |
    fzf --ansi --no-sort --reverse --tiebreak=index \
      --preview 'git show --color=always $(echo {} | grep -o "[a-f0-9]\{7\}" | head -1)' \
      --bind 'enter:execute(git show --color=always $(echo {} | grep -o "[a-f0-9]\{7\}" | head -1) | less -R)'
}

fo() {
  local file
  file=$(fzf --preview 'bat --style=numbers --color=always --line-range :500 {}') &&
    $EDITOR "$file"
}

fcd() {
  local dir
  dir=$(find "${1:-.}" -type d 2>/dev/null | fzf --preview 'eza --tree --level=1 --icons {}') &&
    cd "$dir" || return
}

groot() {
  local root
  root=$(git rev-parse --show-toplevel 2>/dev/null) || return
  cd "$root" || return
}

serve() {
  local port="${1:-8000}"
  echo "Starting HTTP server on http://localhost:$port"
  python3 -m http.server "$port"
}

weather() {
  local location
  if [[ -n "$1" ]]; then
    location="$1"
  elif command -v CoreLocationCLI >/dev/null 2>&1; then
    location=$(CoreLocationCLI --format '%latitude,%longitude' 2>/dev/null)
    [[ -z "$location" ]] && location="${WEATHER_LOCATION:-}"
  else
    location="${WEATHER_LOCATION:-}"
  fi
  curl -s "wttr.in/${location}"
}

cheat() {
  curl -s "cheat.sh/$1"
}

# ============================================================================
# LAZYGIT & WORKTREES
# ============================================================================

lgw() {
  if [ -z "$1" ]; then
    echo "Usage: lgw <branch-name> [base-branch]"
    echo "Creates a new worktree and opens it in lazygit"
    return 1
  fi
  local branch="$1"
  local base="${2:-main}"
  local worktree_path="$HOME/code/worktrees/$branch"

  mkdir -p "$HOME/code/worktrees"
  git worktree add "$worktree_path" "$base"
  lazygit --worktree "$worktree_path"
}

cw() {
  local worktree_path="$HOME/code/worktrees"
  if [ -z "$1" ]; then
    cd "$worktree_path" || return
  else
    cd "$worktree_path/$1" || return
  fi
}

th() {
  if ! command -v treehouse >/dev/null 2>&1; then
    echo "treehouse is not installed or not on PATH"
    return 1
  fi

  if [ $# -eq 0 ]; then
    treehouse
    return
  fi

  local target="$1"
  local repo_path=""

  if [ -d "$target/.git" ]; then
    repo_path="$target"
  elif [ -d "$HOME/code/$target/.git" ]; then
    repo_path="$HOME/code/$target"
  else
    echo "Usage: th [repo-path|repo-name]"
    return 1
  fi

  cd "$repo_path" || return 1
  treehouse
}

lw() {
  echo "=== Git Worktrees ==="
  git worktree list
  echo ""
  echo "=== Worktrees Directory ==="
  ls -la "$HOME/code/worktrees" 2>/dev/null || echo "No worktrees directory found"
}
