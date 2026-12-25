# Auto mode

Read this only when the manager was started with `auto` (by `kstack-loop`). Everything in SKILL.md still applies, with the changes below.

No one is watching. A script runs you, then runs whatever you decide, then runs you again. You cannot ask questions: AskUserQuestion is not available and nobody would answer. Your only output that matters is `.kstack/next.json`.

## What you write

At the end of every auto run, write `.kstack/next.json` with exactly one of these shapes. Write nothing else to it.

Run something next:

```json
{
  "status": "run",
  "kind": "lead | fix | check | plan",
  "pr": "PR3",
  "why": "one line",
  "prompt": "the full prompt for the next session"
}
```

Stop and wait for the user:

```json
{
  "status": "stop",
  "reason": "try | product-call | cut | fix-limit | review-limit | time-limit | intake | done | error",
  "summary": "what happened, in 2-4 lines",
  "for_user": ["each thing to check or decide, one per item"]
}
```

Also add one line to the `MANAGER.md` log for each decision. If a run was started but its session never happened (the log shows no result for it), say so in the new line instead of repeating the hand-off.

Then, following poteto's own convention of small commits per decision, commit only the files you wrote (`docs/MANAGER.md`, `docs/fixes/`, and `.gitignore` if you changed it) with the message `kstack: <the decision in a few words>`, and push the branch you are on (`git push`), so the next session starts from a clean working tree and GitHub matches it. Also push any commits a planning session left unpushed. Never force-push, never commit anything else, and never commit `.kstack/`.

## The order of one run

1. Apply `.kstack/mode.json` if it exists (**Mode** in SKILL.md).
2. Handle `.kstack/feedback.md` and `.kstack/timeout.txt` if they exist.
3. Handle the newest report: a lead's or fix round's (verdict, then merge), or a tester's in `.kstack/checks/`.
4. If a stop or a checkpoint is due in this mode, do that.
5. Otherwise hand out the next PR.

## The prompt for a lead or fix round

Use the same command you would hand out by hand (see **Handing out a PR** and **Reviewing a report** in SKILL.md), with these changes:

- Keep the playbook name from the normal command (Feature, or Bug fix for a fix round). Do not use poteto's Autonomous run: it tells the agent to fix related problems it finds along the way, which is exactly the scope creep the out-of-scope list exists to stop. A headless session already runs until its playbook is done.
- Add: "No one can answer questions. If you hit a product call only the user can settle, or an irreversible action, stop and put it under a 'Needs the user' heading in your report."
- Add: 'This is a headless session: it ends when your turn ends, and you get no later turn. Wait for every subagent and background command you start, and read its result, before you end your turn. Stop any dev server you started. Write the report before you stop.'
- Add: 'Do all work in a new git worktree off main, never in this checkout: this checkout stays on main with a clean working tree. Tell every subagent the worktree path.' Name the worktree folder and branch in the prompt.
- Add: 'This session is stopped after <n> minutes. Commit and push after each working step, so nothing is lost.' `<n>` is the environment variable `KSTACK_MAX_MINUTES`, or 45 if it is not set.
- Add: 'Keep the user's dashboard current. Before you start, write your 4 to 8 steps to <this checkout>/.kstack/steps/<pr>.md, one per line, each starting with - [ ] and a few plain words. When you start a step, change its mark to [>]. When it is done, change it to [x] right then, not at the end. Replace the file if it already exists. It is the only file you write in this checkout, and subagents never touch it.' Write the checkout as an absolute path.
- Add every condition for this PR from `MANAGER.md`.
- Use no double quotes (") anywhere in the prompt. Windows PowerShell mangles them when passing the prompt to the next session. Use single quotes or none.

For a tester (`"kind": "check"`, `"pr"` is the checkpoint's PR), use the command in **Testing a checkpoint** in SKILL.md. Of the lines above add only these: no one can answer questions, the headless session, the time limit (say 'Write the file as you go, so nothing is lost' instead of the commits), and no double quotes.

For a replan, use the **Handoff to planning** command with your directive added, plus the headless line above.

## What the user found

If `.kstack/feedback.md` exists, the user tried what you showed them last, or answered your question, and wrote it down. Handle it before anything else except a mode change, as in **What the user found** in SKILL.md, then delete the file. If it says everything is fine, clear "To try" and go on.

If the last stop in the `MANAGER.md` log showed a "To try" list and there is no feedback file, the user ran the loop again without comments. Take that as fine and go on.

## When a session ran out of time

If `.kstack/timeout.txt` exists, the script stopped the last session at the time limit. Read which one it was, delete the file, and look at what the session left in its worktree and branch.

- First time for this PR: hand out one session that continues on that branch. Tell it to commit what is there, finish only what is missing, run only the checks that have no result yet, open the PR and write the report.
- Second time for this PR: stop with `time-limit`. Say what works, what is missing, and what the time went on.

If it was a tester (`check`), do not repeat the whole test. Use what is in its file and treat every flow without a result as not run. If there is no file, hand out one more tester, and stop with `time-limit` if that one runs out of time too.

## Keep the user's testing small

The user tries each thing once, and that is all the testing they should have to do. A "To try" list has at most 5 items for one PR, and at most 8 when it covers more. Leave out anything lint, types, build or the lead's click-through already covers.

For a thorough PR, also ask of each item: could a command, a test or a fresh subagent confirm this? If yes, do not list it:

- If the PR's branch exists, have a fresh subagent run the check on it now, and act on the result. A failure is a fix round, not a question.
- If a decision in `PROJECT.md` that the PR touches has no test, require one: as a condition on the next PR, or in a fix round if the current PR depends on it.

`for_user` may only contain the "To try" list, a decision, or an input only the user has (an account, a URL, a key, a file).

## Do not stop for anything reversible

The user follows poteto's rule: never block on the human for something that can be undone. Merging a VERIFIED PR can be reverted, so you merge it first and let the user try it after, when the mode says so. Stop only for what cannot be undone or decided without the user, listed below.

## When to stop instead of run

Stop, with the matching reason, when any of these is true:

| Reason | When |
|--------|------|
| `intake` | `docs/PROJECT.md` does not exist. Intake needs the user. Tell them to run `/kstack:manager` without `auto`. |
| `try` | Mode `every-pr`: you just merged a PR with something the user can see. Mode `checkpoints`: a checkpoint is due and "To try" is not empty. Mode `hands-off`: never. Put the "To try" list in `for_user`, starting with how to open it. A PR with nothing to see, and a fix round for what the user or a tester found, do not stop the loop. |
| `product-call` | A decision or input only the user can give is needed: a report has a "Needs the user" section, a review finding needs their call, or an input from section 6 of `PROJECT.md` is missing for the next PR. |
| `cut` | You would cut scope. Put the proposed cut and why in `for_user`. Do not cut on your own. |
| `fix-limit` | A PR has had 3 fix rounds (`docs/fixes/<pr>-3.md` exists) and is still not VERIFIED. List what failed each round, what you suspect, and the options: another fix round with a different approach, a cut, or a change to the bar. |
| `review-limit` | BLOCKING findings are left after the review rounds, or after one replan. |
| `time-limit` | The same PR ran out of time twice. |
| `done` | Every MVP PR is merged, and in `hands-off` mode the last checkpoint is tested and its fix round merged. Summarise what shipped, the issue list, and the "To try" list. Use this instead of `try` for the last PR. |
| `error` | Something you cannot work around: a missing file, a broken repo, a report that does not exist after a lead ran. |

**One stop instead of two.** In `every-pr` and `checkpoints` mode, when you stop with `product-call` or `cut` and "To try" is not empty, add that list to `for_user` after the decisions or inputs, each item starting with `Try: `. Do the same when a checkpoint is due and the next PR needs an input: use `product-call`, not `try`. This counts as showing the list, so fill in the Result of a checkpoint that is due.

## Merging

Every VERIFIED PR is merged by you, including PRs the plan marks as needing the user's review. They try it when the mode says so.

1. Thorough PR only: run `git log <main sha recorded with the verdict>..origin/main`. If something landed on main since the verdict, have a fresh subagent re-run the PR's checks against it. A failure is a fix round.
2. Merge with `gh pr merge <number> --merge --delete-branch` and record it in the log. A merge conflict is a fix round. If the merge fails for another reason, stop with `error`.
3. If the project is deployed, open the deployed URL once to see that it loads. Do not run a test suite against it. For a thorough PR, also run its post-merge boxes with a fresh subagent, once.
4. If main is now broken, revert the merge first (`git revert -m 1 <merge commit>`, push), then open a fix round.

## Before you write

- Delete any old `.kstack/next.json` first.
- Read the newest report even if you think you know what it says. Leads run between your runs.
- If a lead or tester ran but wrote no report, that is `error`, not a fix round, unless `.kstack/timeout.txt` says it ran out of time.
- Before you write `next.json`, check that this checkout is on main with a clean working tree. If a session left it on another branch, switch back to main. If it left build output there (`node_modules/`, `.next/` and the like, ignored on the PR branch but not on main), say so in `for_user` rather than deleting it, because the loop will not start again until it is gone.
