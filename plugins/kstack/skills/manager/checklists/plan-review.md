# PLAN.md review checklist

Inputs: `docs/PROJECT.md` (the requirements), `docs/PLAN.md` (the plan from poteto-mode).

Each item exists because a real plan failed it. Add a new item whenever a new kind of flaw gets through.

## Coverage
- [ ] Every MVP item in `PROJECT.md` is built by some PR.
- [ ] Every item in "Done" is built by some PR. A thorough part also has a verification box for it.
- [ ] Nothing out of scope, and nothing from the later list, is in an MVP PR.

## Order
- [ ] PR1 has the folder structure, lint rules that enforce the boundaries and one verify command, and already shows something the user can open.
- [ ] The data and fixtures the core feature is checked against come before the PRs that need them.
- [ ] MVP PRs come before later ones. Anything `PROJECT.md` says to cut first comes last among them.
- [ ] Every input the user must supply (section 6 of `PROJECT.md`) is needed no earlier than `PROJECT.md` says it will be ready.

## Size
- [ ] The MVP is about 3 to 5 PRs. Small PRs that only make sense together are one PR.
- [ ] Each PR is something the user can open and try, or the plan says why not.
- [ ] Each PR fits one session of about 30 minutes.

## Each PR
- [ ] Uses the layout the dashboard reads: `## PR1: <title>`, then Batch, Check level, Depends on, Goal, Builds, Touches, Verify.
- [ ] A light PR has 1 to 3 verification boxes, and none is an end-to-end suite, a performance check or a post-merge check. More than that is BLOCKING.
- [ ] Only the parts `PROJECT.md` names as thorough are marked `Check level: thorough`. Each of those has a live box with a concrete scenario and a pass predicate.
- [ ] Every verification box can fail. No unmeasured words like "fast" or "works well".
- [ ] Lists the files it may touch. PRs marked independent touch different files.

## Notes from intake
- [ ] Every item under "For the plan review" in `MANAGER.md` is settled by a named PR.

## Guard
- [ ] No PR fixes anything on the "Log only" list.
