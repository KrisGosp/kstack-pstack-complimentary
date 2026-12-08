# kstack: a manager for pstack

A Claude Code skill that sits on top of [pstack](https://github.com/michael-denyer/pstack-claude) (poteto-mode). The manager owns the what and how much is enough. poteto-mode owns the plan, the design and the code.

Requires the pstack plugin.

## How it works

1. Run the manager in your project folder. On the first run it asks for your spec or notes, fills the gaps with suggested answers, and writes `docs/PROJECT.md` and `docs/MANAGER.md`.
2. It prints a poteto-mode Multi-phase plan command. Run it in a new session. That writes `docs/PLAN.md`.
3. The manager checks the plan against the MVP and deadline, then hands out one PR at a time as a command for a fresh lead session.
4. Each lead writes `docs/reports/<pr>.md`. The manager reviews it: accept, fix round, or cut.
5. Reset the manager any time. It starts by reading `docs/`.

## Install

As a plugin, in Claude Code:

    /plugin marketplace add KrisGosp/kstack-pstack-complimentary
    /plugin install workflow@agent-workflow

Run it as `/workflow:manager`.

Or as a plain skill: copy the folder `plugins/workflow/skills/manager` into your personal skills folder (`~/.claude/skills/`, on Windows `C:\Users\<you>\.claude\skills\`). Run it as `/manager`.
