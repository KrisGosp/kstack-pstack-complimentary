# kstack: a manager for pstack

kstack adds a project manager on top of [pstack](https://github.com/cursor/plugins/tree/main/pstack) (poteto-mode) in Claude Code.

- **pstack** owns how each piece of work is done: planning, design, code and verification.
- **kstack** owns what gets done and how much is enough: scope, deadline, priorities, what to cut, and whether each piece really passed.

You talk to the manager. It writes the project brief, has poteto-mode plan it, hands out one PR at a time to a fresh poteto-mode session, checks each result, and gives you a short list of things to try, as often as you choose.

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

**1. Brief.** Run `/kstack:manager` and paste whatever you have: a spec, notes, or one sentence. It asks about what is missing, with suggested answers, asks up front for every account, key and URL the project will need, asks how often you want to try the result, and writes `docs/PROJECT.md` for you to approve.

**2. Run.** Run `/kstack:loop`. It plans the project, then works through it PR by PR, each in a fresh session, and stops when it needs you:

- it is time for you to try the result: you get at most 5 things for one PR, 8 for several,
- a decision or an input only you can give,
- a proposed cut to meet the deadline,
- a PR that failed 3 fix rounds or ran out of time twice,
- the MVP is done, or something broke (including hitting your usage limit).

Each session is stopped after 45 minutes, so no step can run for hours. Its commits are kept.

**3. Try it and continue.** Say in the chat what is wrong, or that it is fine. Everything you found becomes one fix round, then the loop goes on.

**Watch it.** The loop gives you a link to a dashboard on your own computer: the whole project, the current batch and the current PR, what is happening right now, and the list of things to try, where you mark what works and what is broken. You can also change the mode and move the checkpoints there. It uses no tokens. It needs [Node.js](https://nodejs.org); without it the loop runs the same.

Keep the chat open while the loop runs. Its log is in `.kstack/loop.log`.

## How often you check

You choose a mode during the brief:

| Mode | You try it | Good for |
|------|------------|----------|
| **Checkpoints** (default) | 2 to 4 times per batch | almost everything |
| **Every PR** | after each PR you can see | short projects, or when the look matters most |
| **Hands-off** | once, at the end | work with clear right and wrong answers |

The manager picks the checkpoints from the plan: early, once you can judge the look; before something that is hard to change or that needs your input; and at the end. In hands-off mode a fresh agent goes through the app at each checkpoint instead of you, and what it finds broken is fixed in one round. It cannot judge taste, so you see a look you dislike only at the end.

Change it any time, in the dashboard or with the loop:

```
/kstack:loop hands-off
/kstack:loop check after PR3 and PR7
```

A change made while the loop runs counts from the next manager step. In every mode the loop still stops for decisions, missing inputs, cuts, and PRs that keep failing.

## How much gets checked

**Light** is the default: lint, types, build, unit tests for tricky logic, and one click-through of what changed. No end-to-end suites, no performance checks, no review agent per PR. You find the rest by using it. The mode does not change this.

**Thorough** is for parts where a mistake is expensive, such as payments, logins or data you cannot recover. An independent agent reruns those PRs' checks. Ask for it during the brief, or edit "Check level" in section 3 of `docs/PROJECT.md`.

## Prefer to drive it by hand?

Skip `/kstack:loop` and run `/kstack:manager` after each step. It tells you the exact command to paste into a new session each time.

## What ends up in your repo

| File | Written by |
|------|-----------|
| `docs/PROJECT.md` | the manager, approved by you |
| `docs/MANAGER.md` | the manager: mode, checkpoints, schedule, issue list, conditions, log |
| `docs/PLAN.md` | a poteto-mode planning session |
| `docs/reports/<pr>.md` | the poteto-mode session that did the PR |
| `docs/fixes/<pr>-*.md` | the manager, when a PR needs another round |
| `.kstack/` | local only, gitignored: your intake answers and the loop's state |
