# kstack: a manager for pstack

A Claude Code skill that sits on top of [pstack](https://github.com/michael-denyer/pstack-claude) (poteto-mode). The manager owns the what and how much is enough. poteto-mode owns the plan, the design and the code.

Requires the pstack plugin.

## How it works

1. Run `/kstack:manager` in your project folder and paste whatever you have when it asks: a spec, rough notes, or nothing but an idea. Existing code counts too. It fills the gaps with suggested answers, and writes `docs/PROJECT.md` and `docs/MANAGER.md`.
2. It prints a poteto-mode Multi-phase plan command. Run it in a new session. That writes `docs/PLAN.md`.
3. The manager checks the plan against the MVP and deadline, then hands out one PR at a time as a command for a fresh lead session.
4. Each lead writes `docs/reports/<pr>.md`. The manager reviews it: accept, fix round, or cut.
5. Reset the manager any time. It starts by reading `docs/`.

## Install

As a plugin, in Claude Code:

    /plugin marketplace add KrisGosp/kstack-pstack-complimentary
    /plugin install kstack@kstack

Run it as `/kstack:manager`.

Or as a plain skill: copy the folder `plugins/kstack/skills/manager` into your personal skills folder (`~/.claude/skills/`, on Windows `C:\Users\<you>\.claude\skills\`). Run it as `/manager`.

## Run it unattended

Once `docs/PROJECT.md` exists, a script can alternate the manager and poteto-mode leads, each in a fresh Claude Code session, until the manager needs you.

From your project folder, on Windows:

    & "C:\path\to\kstack-pstack-complimentary\scripts\kstack-loop.ps1"

On macOS or Linux (needs `jq`):

    /path/to/kstack-pstack-complimentary/scripts/kstack-loop.sh

Each step runs `/kstack:manager auto`, which writes its decision to `.kstack/next.json`. The script then starts the lead, fix round or replan it asked for, and loops. It stops and prints what you need to check or decide when:

- a product call or an input only you can give is needed,
- a PR that needs your review is verified and waits for you to merge it,
- the manager wants to cut scope,
- a PR has failed 3 fix rounds,
- every MVP PR is done, or something breaks (including hitting your usage limit).

Sessions run in auto permission mode. The script stops after 10 steps by default (`-MaxSteps 20` or `kstack-loop.sh 20` to change it). The log is in `.kstack/loop.log`.
