---
name: loop
description: "Runs the kstack manager and poteto-mode leads in turns, each in a fresh Claude Code session, until the manager needs the user. Use for /kstack:loop, once docs/PROJECT.md exists."
disable-model-invocation: true
argument-hint: "[what you found when trying it] [max steps, default 10]"
---

# kstack loop

You start the loop script and report back when it stops. You do not manage the project yourself. The script runs `/kstack:manager auto` and the sessions it asks for.

## Before starting

1. Check that `docs/PROJECT.md` exists in the current folder. If not, stop and tell the user to run `/kstack:manager` first. Intake needs them.
2. Check that `claude` and `gh` are on the PATH. If one is missing, say which and stop.
3. Check that `.kstack/` is in `.gitignore`. Add it if not.
4. Run `git status --porcelain`. If anything is uncommitted, list it and stop: ask the user to commit or discard it first. Leads work in git worktrees, which only contain committed files, so an uncommitted edit (for example a decision added to `docs/PROJECT.md`) is invisible to them.
5. If the user says what they found while trying the last PR, in the arguments or in this chat, add it word for word to `.kstack/feedback.md`. The dashboard may have saved notes there already: keep them. The manager turns it into one fix round. Do not fix anything yourself.
6. Max steps: a bare number in the arguments, or 10.
7. Time limit per session: 45 minutes. Use 90 if section 3 of `docs/PROJECT.md` says `thorough` for the whole project, or what the user asks for.

## Start the dashboard

If `node` is on the PATH, run this from the project folder as a **background** command:

`node "${CLAUDE_SKILL_DIR}/dashboard/server.mjs"`

It prints its address, or says it is already open. Give the user that link. It shows progress live, uses no tokens and answers only this computer. If `node` is missing or it fails, say so in one line and go on: the loop does not need it. Leave it running when the loop stops, because the user marks there what works and what is broken.

## Start it

Run the script from the project folder as a **background** command, so this session stays responsive, with a long timeout (the maximum allowed).

- Windows:
  `powershell.exe -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_SKILL_DIR}/scripts/kstack-loop.ps1" -MaxSteps <n> -MaxMinutes <m>`
- macOS or Linux (needs `jq`):
  `bash "${CLAUDE_SKILL_DIR}/scripts/kstack-loop.sh" <n> <m>`

Then tell the user, in three lines: the loop is running, the dashboard link, it logs to `.kstack/loop.log`, and they should keep this chat open until it stops.

## When it stops

Read the last 30 lines of `.kstack/loop.log` and `.kstack/next.json` if it exists. Tell the user:

- why it stopped (the reason from `next.json`, or the error from the log),
- what happened since it started, one line per step,
- the list of things for them to check or decide, exactly as the manager wrote them.

Do not act on that list yourself. If the reason is `try`, end with: try these, then tell me here what is wrong, or say it is fine, and I start the loop again. If they saved notes in the dashboard, 'go on' is enough. When they answer, go back to **Before starting**. For any other reason, they run `/kstack:loop` again when they have dealt with it.
