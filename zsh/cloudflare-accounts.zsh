# Cloudflare account wrappers backed by 1Password-managed environment files.
# Supports op:// env files and 1Password local .env FIFO mounts without cfman token storage.

export CF_ACCOUNTS_DIR="${CF_ACCOUNTS_DIR:-$HOME/.config/cloudflare-accounts}"

_cf_account_env_file() {
  case "$1" in
    personal|p)
      printf '%s\n' "$CF_ACCOUNTS_DIR/personal.env"
      ;;
    work|w)
      printf '%s\n' "$CF_ACCOUNTS_DIR/work.env"
      ;;
    *)
      return 1
      ;;
  esac
}

_cf_require_command() {
  if ! command -v "$1" >/dev/null 2>&1; then
    printf 'Missing required command: %s\n' "$1" >&2
    return 127
  fi
}

_cf_check_env_file() {
  local account="$1"
  local env_file="$2"

  if [ ! -r "$env_file" ]; then
    printf 'Missing Cloudflare %s env file: %s\n' "$account" "$env_file" >&2
    printf 'Create it as a 1Password local .env mount or with op:// secret references.\n' >&2
    return 1
  fi

  if [ -p "$env_file" ]; then
    return 0
  fi

  if grep -Eq '^CLOUDFLARE_API_TOKEN=' "$env_file" && ! grep -Eq '^CLOUDFLARE_API_TOKEN=op://' "$env_file"; then
    printf 'Refusing to run: %s is a regular file with a plaintext CLOUDFLARE_API_TOKEN.\n' "$env_file" >&2
    printf 'Use a 1Password local .env mount or keep only an op:// secret reference locally.\n' >&2
    return 1
  fi

  if grep -Eq '^CLOUDFLARE_API_KEY=' "$env_file" && ! grep -Eq '^CLOUDFLARE_API_KEY=op://' "$env_file"; then
    printf 'Refusing to run: %s is a regular file with a plaintext CLOUDFLARE_API_KEY.\n' "$env_file" >&2
    printf 'Use a 1Password local .env mount or keep only an op:// secret reference locally.\n' >&2
    return 1
  fi

  if ! grep -Eq '^CLOUDFLARE_API_(TOKEN|KEY)=op://' "$env_file"; then
    printf 'Missing CLOUDFLARE_API_TOKEN or CLOUDFLARE_API_KEY op:// reference in %s\n' "$env_file" >&2
    return 1
  fi
}

_cf_run_wrangler() {
  local account="$1"
  shift

  local env_file
  env_file="$(_cf_account_env_file "$account")" || {
    printf 'Unknown Cloudflare account: %s\n' "$account" >&2
    return 2
  }

  _cf_require_command op || return $?
  _cf_require_command wrangler || return $?
  _cf_check_env_file "$account" "$env_file" || return $?

  op run --env-file "$env_file" -- sh -c '
    if [ -z "${CLOUDFLARE_API_TOKEN:-}" ] && [ -n "${CLOUDFLARE_API_KEY:-}" ]; then
      export CLOUDFLARE_API_TOKEN="$CLOUDFLARE_API_KEY"
      unset CLOUDFLARE_API_KEY
    fi
    exec wrangler "$@"
  ' sh "$@"
}

cfp() {
  _cf_run_wrangler personal "$@"
}

cfw() {
  _cf_run_wrangler work "$@"
}

cfaccounts() {
  cat <<EOF_HELP
Cloudflare account wrappers

Commands:
  cfp <wrangler args>    Run Wrangler with the personal Cloudflare token from 1Password
  cfw <wrangler args>    Run Wrangler with the work Cloudflare token from 1Password

Examples:
  cfp whoami
  cfw whoami
  cfw pages project list
  cfp deploy

Config files:
  $CF_ACCOUNTS_DIR/personal.env
  $CF_ACCOUNTS_DIR/work.env

Each env file should be either a 1Password local .env mount or contain op:// references.
1Password-generated CLOUDFLARE_API_KEY values are normalized to CLOUDFLARE_API_TOKEN for Wrangler.
EOF_HELP
}
