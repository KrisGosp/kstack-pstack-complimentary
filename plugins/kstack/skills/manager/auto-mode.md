# Auto mode

Read this only when the manager was started with `auto` (by `kstack-loop`). Everything in SKILL.md still applies, with the changes below.

No one is watching. A script runs you, then runs whatever you decide, then runs you again. You cannot ask questions: AskUserQuestion is not available and nobody would answer. Your only output that matters is `.kstack/next.json`.

## What you write

At the end of every auto run, write `.kstack/next.json` with exactly one of these shapes. Write nothing else to it.

Run something next:

```json
{
  "status": "run",
  "kind": "lead | fix | plan",
  "pr": "PR3",
  "why": "one line",
  "prompt": "the full prompt for the next session"
}
```

Stop and wait for the user:

```json
{
  "status": "stop",
  "reason": "product-call | cut | fix-limit | review-limit | intake | done | error",
  "summary": "what happened, in 2-4 lines",
  "for_user": ["each thing to check or decide, one per item"]
}
```

Also add one line to the `MANAGER.md` log for each decision. If a run was started but its session never happened (the log shows no result for it), say so in the new line instead of repeating the hand-off.

Then, following poteto's own convention of small commits per decision, commit only the files you wrote (`docs/MANAGER.md`, `docs/fixes/`, and `.gitignore` if you changed it) with the message `kstack: <the decision in a few words>`, and push the branch you are on (`git push`), so the next session starts from a clean working tree and GitHub matches it. Also push any commits a planning session left unpushed. Never force-push, never commit anything else, and never commit `.kstack/`.

## The prompt for a lead or fix round

Use the same command you would hand out by hand (see **Handing out a PR** and **Reviewing a report** in SKILL.md), with these changes:

- Keep the playbook name from the normal command (Feature, or Bug fix for a fix round). Do not use poteto's Autonomous run: it tells the agent to fix related problems it finds along the way, which is exactly the scope creep the out-of-scope list exists to stop. A headless session already runs until its playbook is done.
- Add: "No one can answer questions. If you hit a product call only the user can settle, or an irreversible action, stop and put it under a 'Needs the user' heading in your report."
- Add: 'This is a headless session: it ends when your turn ends, and you get no later turn. Wait for every subagent and background command you start, and read its result, before you end your turn. Stop any dev server you started. Write the report before you stop.'
- Add: 'Do all work in a new git worktree off main, never in this checkout: this checkout stays on main with a clean working tree. Tell every subagent the worktree path.' Name the worktree folder and branch in the prompt.
- Add every condition for this PR from `MANAGER.md`.
- Use no double quotes (") anywhere in the prompt. Windows PowerShell mangles them when passing the prompt to the next session. Use single quotes or none.

For a replan, use the **Handoff to planning** command with your directive added, plus the headless line above.

## Never hand the user a check a command can do

Human review is the most expensive check there is. Before you put anything in `for_user`, ask: could a command, a test or a fresh subagent confirm this? If yes, do not list it:

- If the PR's branch exists, have a fresh subagent run the check on it now, and act on the result. A failure is a fix round, not a question.
- If a decision in `PROJECT.md` has no test, require one: as a condition on the next PR, or in a fix round if the current PR depends on it.

`for_user` may only contain what needs the user: a decision, or an input only they have (an account, a URL, a key, a file). How something looks and feels never stops the loop: add it to "Look at when done" in `MANAGER.md`, with what you already checked.

## Do not stop for anything reversible

The user follows poteto's rule: never block on the human for something that can be undone. Merging a VERIFIED PR can be reverted, so you merge it. Stop only for what cannot be undone or decided without the user, listed below.

## When to stop instead of run

Stop, with the matching reason, when any of these is true:

| Reason | When |
|--------|------|
| `intake` | `docs/PROJECT.md` does not exist. Intake needs the user. Tell them to run `/kstack:manager` without `auto`. |
| `product-call` | A decision or input only the user can give is needed: a report has a "Needs the user" section, a review finding needs their call, or an input from section 6 of `PROJECT.md` is missing for the next PR. |
| `cut` | You would cut scope. Put the proposed cut and why in `for_user`. Do not cut on your own. |
| `fix-limit` | A PR has had 3 fix rounds (`docs/fixes/<pr>-3.md` exists) and is still not VERIFIED. List what failed each round, what you suspect, and the options: another fix round with a different approach, a cut, or a change to the bar. |
| `review-limit` | An adversarial review loop ended with BLOCKING findings left. |
| `done` | Every MVP PR is merged and its post-merge checks passed. Summarise what shipped, the issue list, and the "Look at when done" list. |
| `error` | Something you cannot work around: a missing file, a broken repo, a report that does not exist after a lead ran. |

## Merging

Every VERIFIED PR is merged by you, including PRs the plan marks as needing the user's review. Those get an entry in "Look at when done" instead of a stop.

1. Before merging, run `git log <main sha recorded with the verdict>..origin/main`. If something landed on main since the verdict (for example a new decision in `PROJECT.md`), have a fresh subagent re-run the PR's checks against it. A failure is a fix round.
2. Merge with `gh pr merge <number> --merge --delete-branch` and record it in the log. If the merge fails, stop with `error`.
3. Run the PR's post-merge boxes (for example checks against the deployed site) with a fresh subagent. If one fails and main is now broken, revert the merge first (`git revert -m 1 <merge commit>`, push), then open a fix round.

## Before you write

- Delete any old `.kstack/next.json` first.
- Read the newest report even if you think you know what it says. Leads run between your runs.
- If a lead ran but wrote no report, that is `error`, not a fix round.
- Before you write `next.json`, check that this checkout is on main with a clean working tree. If a session left it on another branch, switch back to main. If it left build output there (`node_modules/`, `.next/` and the like, ignored on the PR branch but not on main), say so in `for_user` rather than deleting it, because the loop will not start again until it is gone.
