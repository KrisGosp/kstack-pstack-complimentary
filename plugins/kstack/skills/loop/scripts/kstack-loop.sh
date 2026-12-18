#!/usr/bin/env bash
# Runs the kstack manager and poteto-mode leads in turns, each in a fresh
# Claude Code session, until the manager says stop.
#
# Usually started by /kstack:loop. To run it by hand, from your project folder:
#   <kstack plugin>/skills/loop/scripts/kstack-loop.sh [max-steps]
#
# Needs: claude, jq. Logs go to .kstack/loop.log.
set -uo pipefail

MAX_STEPS="${1:-10}"
PERMISSION_MODE="${KSTACK_PERMISSION_MODE:-auto}"
STATE_DIR=".kstack"
NEXT_FILE="$STATE_DIR/next.json"
LOG_FILE="$STATE_DIR/loop.log"
mkdir -p "$STATE_DIR"

# A headless session ends its turn while its subagents still run in the
# background, and claude -p wakes it when they finish. By default it only waits
# 10 minutes, then kills them, so a lead whose builder takes longer ends with
# no report. Wait up to 2 hours instead. Not 0 (forever): a dev server left
# running in the background would hang the loop.
export CLAUDE_CODE_PRINT_BG_WAIT_CEILING_MS="${CLAUDE_CODE_PRINT_BG_WAIT_CEILING_MS:-7200000}"

log() { printf '%s  %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" | tee -a "$LOG_FILE"; }

# Each call is a new, top-level session, so leads can spawn their own subagents.
run_claude() { claude -p "$1" --permission-mode "$PERMISSION_MODE"; }

command -v jq >/dev/null || { log "jq is not installed. Stopping."; exit 1; }
[ -f docs/PROJECT.md ] || { log "No docs/PROJECT.md. Run /kstack:manager by hand first; intake needs you."; exit 1; }

for ((step = 1; step <= MAX_STEPS; step++)); do
  rm -f "$NEXT_FILE"

  log "Step $step - manager"
  run_claude "/kstack:manager auto" || { log "Manager session failed. Usage limit or error. Stopping."; exit 1; }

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

  log "Step $step - $(jq -r '.kind' "$NEXT_FILE") $(jq -r '.pr' "$NEXT_FILE"): $(jq -r '.why' "$NEXT_FILE")"
  run_claude "$prompt" || { log "Session failed. Usage limit or error. Stopping."; exit 1; }
done

log "Reached $MAX_STEPS steps without a stop. Stopping so you can look."
