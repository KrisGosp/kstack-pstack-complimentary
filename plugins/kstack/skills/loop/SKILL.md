---
name: loop
description: "Runs the kstack manager and poteto-mode leads in turns, each in a fresh Claude Code session, until the manager needs the user. Use for /kstack:loop, once docs/PROJECT.md exists."
disable-model-invocation: true
argument-hint: "[every-pr | checkpoints | hands-off] [what you found when trying it] [max steps, default 30]"
---

# kstack loop

You start the loop script and report back when it stops. You do not manage the project yourself. The script runs `/kstack:manager auto` and the sessions it asks for.

## Before starting

1. Check that `docs/PROJECT.md` exists in the current folder. If not, stop and tell the user to run `/kstack:manager` first. Intake needs them.
2. Check that `claude` and `gh` are on the PATH. If one is missing, say which and stop.
3. Check that `.kstack/` is in `.gitignore`. Add it if not.
4. Run `git status --porcelain`. If anything is uncommitted, list it and stop: ask the user to commit or discard it first. Leads work in git worktrees, which only contain committed files, so an uncommitted edit (for example a decision added to `docs/PROJECT.md`) is invisible to them.
5. If the user says what they found while trying the last PR, in the arguments or in this chat, add it word for word to `.kstack/feedback.md`. The dashboard may have saved notes there already: keep them. The manager turns it into one fix round. Do not fix anything yourself.
6. Mode: how often the user tries the result. `every-pr` is after each PR they can see, `checkpoints` is at 2 to 4 points the manager picks from the plan, `hands-off` is only at the end, with an agent testing at the checkpoints.
   - If the user names a mode, or the PRs after which they want to look (in the arguments or in this chat, in any wording), write it to `.kstack/mode.json`: `{"mode": "checkpoints", "after": ["PR3", "PR7"]}`. Leave out the key they did not mention. If the file exists, keep its other key. If they name PRs and no mode, use `checkpoints`. This is a setting, not feedback: keep it out of `feedback.md`.
   - If they name none, and neither `.kstack/mode.json` nor `docs/MANAGER.md` has a mode (a line starting with `Mode:`), ask once with AskUserQuestion: Checkpoints (Recommended), Every PR or Hands-off. Write the answer to `.kstack/mode.json`.
   - Otherwise do not ask. The manager applies the file, you never edit `MANAGER.md`.
7. Max steps: a bare number in the arguments, or 30. A step is one session that plans, builds, fixes or tests.
8. Time limit per session: 45 minutes. Use 90 if section 3 of `docs/PROJECT.md` says `thorough` for the whole project, or what the user asks for.

## Start the dashboard

If `node` is on the PATH, run this from the project folder as a **background** command:

`node "${CLAUDE_SKILL_DIR}/dashboard/server.mjs"`

It prints its address, or says it is already open. Give the user that link. It shows progress live, uses no tokens and answers only this computer. If `node` is missing or it fails, say so in one line and go on: the loop does not need it. Leave it running when the loop stops, because the user marks there what works and what is broken, and can change the mode or move a checkpoint.

## Start it

Run the script from the project folder as a **background** command, so this session stays responsive, with a long timeout (the maximum allowed).

- Windows:
  `powershell.exe -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_SKILL_DIR}/scripts/kstack-loop.ps1" -MaxSteps <n> -MaxMinutes <m>`
- macOS or Linux (needs `jq`):
  `bash "${CLAUDE_SKILL_DIR}/scripts/kstack-loop.sh" <n> <m>`

Then tell the user, in four short lines: the loop is running and in which mode, the dashboard link, it logs to `.kstack/loop.log`, and they should keep this chat open until it stops.

## When it stops

Read the last 30 lines of `.kstack/loop.log` and `.kstack/next.json` if it exists. Tell the user:

- why it stopped (the reason from `next.json`, or the error from the log),
- what happened since it started, one line per step,
- the list of things for them to check or decide, exactly as the manager wrote them.

Do not act on that list yourself. If the reason is `try`, end with: try these, then tell me here what is wrong, or say it is fine, and I start the loop again. If they saved notes in the dashboard, 'go on' is enough. When they answer, go back to **Before starting**. If the reason is another one but some items start with `Try: `, ask for both: the decision or input, and what they found. Save what they found, and any decision they give you, to `.kstack/feedback.md` as in step 5. For any other reason, they run `/kstack:loop` again when they have dealt with it.
