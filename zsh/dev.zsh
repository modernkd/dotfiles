# ============================================================================
# GENERIC DEV HELPERS
# ============================================================================
# Put private or machine-specific repository helpers in ~/.zsh/local.zsh.
# That file is sourced automatically by ~/.zshrc and never tracked in git.
# ============================================================================

pldev() {
  if ! command -v portless >/dev/null 2>&1; then
    echo "portless is not installed (npm install -g portless)" >&2
    return 1
  fi
  if [ "$#" -lt 2 ]; then
    echo "Usage: pldev <name> <command...>" >&2
    return 1
  fi
  portless "$@"
}

agents-dir() {
  local target="${AGENTS_DIR:-$HOME/.agents}"
  if [ -d "$target" ]; then
    cd "$target" || return
  else
    echo "Directory not found: $target" >&2
    return 1
  fi
}

skills-list() {
  local skills_dir="${AGENTS_DIR:-$HOME/.agents}/skills"
  if [ ! -d "$skills_dir" ]; then
    echo "No skills directory found at $skills_dir" >&2
    return 1
  fi
  find "$skills_dir" -mindepth 1 -maxdepth 1 -type d -exec basename {} \; | sort
}
