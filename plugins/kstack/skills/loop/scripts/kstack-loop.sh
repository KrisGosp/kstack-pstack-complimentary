#!/usr/bin/env bash
# Runs the kstack manager and poteto-mode leads in turns, each in a fresh
# Claude Code session, until the manager says stop.
#
# Usually started by /kstack:loop. To run it by hand, from your project folder:
#   <kstack plugin>/skills/loop/scripts/kstack-loop.sh [max-steps] [max-minutes]
#
# max-steps (default 30) is the most plan, lead, fix or tester sessions to start.
# A session that runs longer than max-minutes (default 45) is stopped, and the
# manager decides how to go on.
#
# Needs: claude, jq. Logs go to .kstack/loop.log.
set -uo pipefail

MAX_STEPS="${1:-30}"
export KSTACK_MAX_MINUTES="${2:-45}"
PERMISSION_MODE="${KSTACK_PERMISSION_MODE:-auto}"
STATE_DIR=".kstack"
NEXT_FILE="$STATE_DIR/next.json"
LOG_FILE="$STATE_DIR/loop.log"
PROMPT_FILE="$STATE_DIR/prompt.txt"
TIMED_OUT=124
mkdir -p "$STATE_DIR"

# A headless session ends its turn while its subagents still run in the
# background, and claude -p wakes it when they finish. By default it only waits
# 10 minutes, then kills them, so a lead whose builder takes longer ends with
# no report. Wait up to the session's time limit instead.
export CLAUDE_CODE_PRINT_BG_WAIT_CEILING_MS="${CLAUDE_CODE_PRINT_BG_WAIT_CEILING_MS:-$((KSTACK_MAX_MINUTES * 60000))}"

log() { printf '%s  %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" | tee -a "$LOG_FILE"; }

# Each call is a new, top-level session, so leads can spawn their own subagents.
# set -m gives claude its own process group, so it can be stopped with everything
# it started. macOS has no timeout command, so this counts the time itself.
claude_pid=""
stop_claude() {
  [ -n "$claude_pid" ] || return 0
  kill -TERM -- "-$claude_pid" 2>/dev/null
  sleep 5
  kill -KILL -- "-$claude_pid" 2>/dev/null
}
trap 'stop_claude; exit 130' INT TERM

# Tells the dashboard which session runs now, so it can follow the right log.
save_session() {
  jq -n --arg state "$1" --arg id "$2" --arg kind "$3" --arg pr "$4" --argjson pid "$$" --argjson minutes "$KSTACK_MAX_MINUTES" \
    --arg started "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
    '{state: $state, id: $id, kind: $kind, pr: $pr, pid: $pid, minutes: $minutes, started: $started}' > "$STATE_DIR/session.json"
}

run_claude() {
  local deadline code id
  id=$(uuidgen | tr 'A-Z' 'a-z')
  save_session running "$id" "$2" "$3"
  printf '%s' "$1" > "$PROMPT_FILE"
  deadline=$((SECONDS + KSTACK_MAX_MINUTES * 60))
  set -m
  claude -p --session-id "$id" --permission-mode "$PERMISSION_MODE" < "$PROMPT_FILE" &
  claude_pid=$!
  set +m
  while kill -0 "$claude_pid" 2>/dev/null; do
    if ((SECONDS >= deadline)); then
      stop_claude
      wait "$claude_pid" 2>/dev/null
      claude_pid=""
      return "$TIMED_OUT"
    fi
    sleep 2
  done
  wait "$claude_pid"
  code=$?
  claude_pid=""
  return "$code"
}

command -v jq >/dev/null || { log "jq is not installed. Stopping."; exit 1; }
[ -f docs/PROJECT.md ] || { log "No docs/PROJECT.md. Run /kstack:manager by hand first; intake needs you."; exit 1; }
trap 'save_session stopped "" "" ""' EXIT

for ((step = 1; step <= MAX_STEPS; step++)); do
  rm -f "$NEXT_FILE"

  log "Step $step - manager"
  run_claude "/kstack:manager auto" manager ""
  code=$?
  [ "$code" -ne "$TIMED_OUT" ] || { log "Manager session stopped after $KSTACK_MAX_MINUTES minutes. Stopping."; exit 1; }
  [ "$code" -eq 0 ] || { log "Manager session failed (exit $code). Usage limit or error. Stopping."; exit 1; }

  [ -f "$NEXT_FILE" ] || { log "Manager wrote no .kstack/next.json. Stopping."; exit 1; }
  jq -e . "$NEXT_FILE" >/dev/null 2>&1 || { log "next.json is not valid JSON. Stopping."; exit 1; }

  status=$(jq -r '.status' "$NEXT_FILE")
  if [ "$status" = "stop" ]; then
    log "STOP ($(jq -r '.reason' "$NEXT_FILE")): $(jq -r '.summary' "$NEXT_FILE")"
    jq -r '.for_user[]? | "  - " + .' "$NEXT_FILE" | tee -a "$LOG_FILE"
    exit 0
  fi

  prompt=$(jq -r '.prompt // empty' "$NEXT_FILE")
  if [ "$status" != "run" ] || [ -z "$prompt" ]; then
    log "next.json has no valid status or prompt. Stopping."; exit 1
  fi

  kind=$(jq -r '.kind // empty' "$NEXT_FILE")
  pr=$(jq -r '.pr // empty' "$NEXT_FILE")
  what="$kind $pr"
  log "Step $step - $what: $(jq -r '.why' "$NEXT_FILE")"
  run_claude "$prompt" "$kind" "$pr"
  code=$?
  if [ "$code" -eq "$TIMED_OUT" ]; then
    log "$what stopped after $KSTACK_MAX_MINUTES minutes. The manager decides how to go on."
    echo "$what stopped after $KSTACK_MAX_MINUTES minutes" > "$STATE_DIR/timeout.txt"
    continue
  fi
  [ "$code" -eq 0 ] || { log "$what failed (exit $code). Usage limit or error. Stopping."; exit 1; }
done

log "Reached $MAX_STEPS steps without a stop. Stopping so you can look."
