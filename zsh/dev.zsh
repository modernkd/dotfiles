# ============================================================================
# CRAFT AGENT CLI
# ============================================================================

export CRAFT_APP_ROOT="$HOME/code/craft-agents-oss"
export CRAFT_DEV_RUNTIME=1

# ============================================================================
# GATHERING-PLACE / NABBIT DEV HELPERS
# ============================================================================

GP_DIR="$HOME/code/gathering-place-v2"
NABBIT_DIR="$HOME/code/nabbit"
GP_PORT=1355
GP_HOST=app.localhost
NABBIT_PORT=8080

startgp() {
  echo "[gp] Starting gathering-place on http://${GP_HOST}:${GP_PORT}..."
  cd "$GP_DIR" || return
  [[ -d .next ]] && mv .next .next.bak 2>/dev/null
  portless app bun dev --force &
  code "$GP_DIR"
  (
    while ! portless list 2>/dev/null | grep -q "${GP_HOST}"; do
      sleep 1
    done
    open "http://${GP_HOST}:${GP_PORT}"
  ) &
}

startnabbit() {
  cd "$NABBIT_DIR" || return

  if ! docker info >/dev/null 2>&1; then
    if colima status 2>/dev/null | grep -q "is running"; then
      echo "[nabbit] Colima running but Docker unreachable, restarting..."
      colima stop
    fi
    echo "[nabbit] Starting Colima..."
    colima start --cpu 4 --memory 8 --disk 60
  fi

  echo "[nabbit] Starting dependencies (docker compose)..."
  docker compose --profile dev up -d

  local log_file="$NABBIT_DIR/.nabbit-webserver.log"
  echo "[nabbit] Starting webserver (log: $log_file)..."

  (
    set -a
    [ -f .env ] && . ./.env
    [ -f .env.local ] && . ./.env.local
    set +a

    export DATABASE_URL="${DATABASE_URL:-postgres://postgres:postgres@localhost:6432/postgres?sslmode=disable}"
    export PORT="${NABBIT_PORT}"
    export CGO_CFLAGS="${CGO_CFLAGS:--I/opt/homebrew/include}"
    export CGO_LDFLAGS="${CGO_LDFLAGS:--L/opt/homebrew/lib -ljpeg}"

    nohup go run ./cmd/webserver >"$log_file" 2>&1
  ) &

  echo "[nabbit] Webserver PID: $!"
}

testnabbit() {
  cd "$NABBIT_DIR" || return
  set -a
  [ -f .env ] && . ./.env
  [ -f .env.test ] && . ./.env.test
  export ENVIRONMENT=test
  set +a

  if [[ -n "$1" ]]; then
    local arg="${1##*/}"
    [[ "$arg" != *_test.go ]] && arg="${arg}_test.go"
    local filepath="$NABBIT_DIR/integration_test/$arg"

    if [[ -f "$filepath" ]]; then
      local pattern
      pattern=$(command grep -oE 'suite\.Run\("[^"]+' "$filepath" \
        | sed 's/suite\.Run("//' \
        | tr '\n' '|' \
        | sed 's/|$//')
      if [[ -n "$pattern" ]]; then
        echo "[nabbit] Running tests from $arg..."
        gotestsum --format=testname -- -timeout 700s ./integration_test/... -count=1 -run "$pattern"
      else
        echo "[nabbit] No suite.Run calls found in $arg"
        return 1
      fi
    else
      echo "[nabbit] File not found: $filepath, treating as -run pattern..."
      gotestsum --format=testname -- -timeout 700s ./integration_test/... -count=1 -run "$1"
    fi
  else
    echo "[nabbit] Running all integration tests..."
    gotestsum --format=testname -- -timeout 700s ./integration_test/... -count=1
  fi
}

killgp() {
  local pids
  pids=$(lsof -ti tcp:${GP_PORT} 2>/dev/null)
  if [[ -z "$pids" ]]; then
    echo "[gp] Nothing running on :${GP_PORT}"
  else
    echo "[gp] Killing PIDs on :${GP_PORT}: $pids"
    echo "$pids" | xargs kill -9
  fi
}

killnabbit() {
  local pids
  pids=$(lsof -ti tcp:${NABBIT_PORT} 2>/dev/null)
  if [[ -z "$pids" ]]; then
    echo "[nabbit] Nothing running on :${NABBIT_PORT}"
  else
    echo "[nabbit] Killing PIDs on :${NABBIT_PORT}: $pids"
    echo "$pids" | xargs kill
  fi

  echo "[nabbit] Stopping docker compose..."
  cd "$NABBIT_DIR" && docker compose --profile dev down
}

# ============================================================================
# COMMAND CENTER HELPERS
# ============================================================================

CC_DIR="$HOME/code/command-center"

cc() {
  cd "$CC_DIR" || return
}

startcc() {
  echo "[cc] Restarting Command Center local bridge..."
  (cd "$CC_DIR" && npm run local-bridge:restart-agent)
}

restartcc() {
  startcc
}

smokecc() {
  (cd "$CC_DIR" && npm run local-bridge:smoke)
}

logcc() {
  (cd "$CC_DIR" && npm run local-bridge:logs)
}

healthcc() {
  curl -sS http://127.0.0.1:9731/health | python3 -m json.tool
}

tunnelcc() {
  curl -sS http://127.0.0.1:9731/api/tunnel/status | python3 -m json.tool
}
