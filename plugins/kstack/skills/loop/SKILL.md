---
name: loop
description: "Runs the kstack manager and poteto-mode leads in turns, each in a fresh Claude Code session, until the manager needs the user. Use for /kstack:loop, once docs/PROJECT.md exists."
disable-model-invocation: true
argument-hint: "[max steps, default 10]"
---

# kstack loop

You start the loop script and report back when it stops. You do not manage the project yourself. The script runs `/kstack:manager auto` and the sessions it asks for.

## Before starting

1. Check that `docs/PROJECT.md` exists in the current folder. If not, stop and tell the user to run `/kstack:manager` first. Intake needs them.
2. Check that `claude` and `gh` are on the PATH. If one is missing, say which and stop.
3. Check that `.kstack/` is in `.gitignore`. Add it if not.
4. Run `git status --porcelain`. If anything is uncommitted, list it and stop: ask the user to commit or discard it first. Leads work in git worktrees, which only contain committed files, so an uncommitted edit (for example a decision added to `docs/PROJECT.md`) is invisible to them.
5. Max steps: the number in the arguments, or 10.

## Start it

Run the script from the project folder as a **background** command, so this session stays responsive, with a long timeout (the maximum allowed).

- Windows:
  `powershell.exe -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_SKILL_DIR}/scripts/kstack-loop.ps1" -MaxSteps <n>`
- macOS or Linux (needs `jq`):
  `bash "${CLAUDE_SKILL_DIR}/scripts/kstack-loop.sh" <n>`

Then tell the user, in two lines: the loop is running, it logs to `.kstack/loop.log`, and they should keep this chat open until it stops.

## When it stops

Read the last 30 lines of `.kstack/loop.log` and `.kstack/next.json` if it exists. Tell the user:

- why it stopped (the reason from `next.json`, or the error from the log),
- what happened since it started, one line per step,
- the list of things for them to check or decide, exactly as the manager wrote them.

Do not act on that list yourself. When the user has dealt with it, they run `/kstack:loop` again.
