# kstack: a manager for pstack

kstack adds a project manager on top of [pstack](https://github.com/cursor/plugins/tree/main/pstack) (poteto-mode) in Claude Code.

- **pstack** owns how each piece of work is done: planning, design, code and verification.
- **kstack** owns what gets done and how much is enough: scope, deadline, priorities, what to cut, and whether each piece really passed.

You talk to the manager. It writes the project brief, has poteto-mode plan it, hands out one PR at a time to a fresh poteto-mode session, and reviews every result with a second, independent agent.

## Install

You need [Claude Code](https://code.claude.com) and the [GitHub CLI](https://cli.github.com) (`gh auth login` once).

In Claude Code, run:

```
/plugin marketplace add cursor/plugins
/plugin install pstack@cursor-plugins
/plugin marketplace add KrisGosp/kstack-pstack-complimentary
/plugin install kstack@kstack
```

Then start a new session. Optionally run `/pstack:setup-pstack` once to pick which models pstack uses.

## Use

Open your project folder in Claude Code (terminal or VS Code).

**1. Brief.** Run `/kstack:manager` and paste whatever you have: a spec, notes, or one sentence. It asks about what is missing, with suggested answers, and asks for every account, key and URL the project will need up front, and writes `docs/PROJECT.md` for you to approve.

**2. Run.** Run `/kstack:loop`. It plans the project, then works through it PR by PR, each in a fresh session, and stops when it needs you:

- a decision or an input only you can give,
- a proposed cut to meet the deadline,
- a PR that failed 3 fix rounds,
- the MVP is done, or something broke (including hitting your usage limit).

It merges every PR that passes its independent review, since a merge can be undone. Things only a person can judge, like how a page looks, go on a "Look at when done" list instead of stopping the run.

**3. Continue.** Deal with what it lists, then run `/kstack:loop` again.

Keep the chat open while the loop runs. Its log is in `.kstack/loop.log`.

## Prefer to drive it by hand?

Skip `/kstack:loop` and run `/kstack:manager` after each step. It tells you the exact command to paste into a new session each time.

## What ends up in your repo

| File | Written by |
|------|-----------|
| `docs/PROJECT.md` | the manager, approved by you |
| `docs/MANAGER.md` | the manager: schedule, issue list, conditions, log |
| `docs/PLAN.md` | a poteto-mode planning session |
| `docs/reports/<pr>.md` | the poteto-mode session that did the PR |
| `docs/fixes/<pr>-<n>.md` | the manager, when a PR needs another round |
| `.kstack/` | local only, gitignored: your intake answers and the loop's state |
