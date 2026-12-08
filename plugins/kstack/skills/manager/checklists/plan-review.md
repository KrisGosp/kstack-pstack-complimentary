# PLAN.md review checklist

Inputs: `docs/PROJECT.md` (the requirements), `docs/PLAN.md` (the plan from poteto-mode).

Each item exists because a real plan failed it. Add a new item whenever a new kind of flaw gets through.

## Coverage
- [ ] Every MVP item in `PROJECT.md` is built by some PR.
- [ ] Every item in "Done" and "How to verify" is checked by some PR's verification box.
- [ ] Nothing out of scope, and nothing from the later list, is in an MVP PR.

## Order
- [ ] PR1 is the foundation: folder structure, lint rules that enforce the boundaries, test setup, a verify routine.
- [ ] The data and fixtures the core feature is checked against come before the PRs that need them.
- [ ] The first PR that produces something runnable creates the project verify skill with `/pstack:create-verification-skill`, and every later live box uses it.
- [ ] MVP PRs come before later ones. Anything `PROJECT.md` says to cut first comes last among them.
- [ ] Every input the user must supply (section 6 of `PROJECT.md`) is needed no earlier than `PROJECT.md` says it will be ready.

## Each PR
- [ ] Has one change with its own evidence.
- [ ] Has a live verification box with a concrete scenario and a pass predicate, not only tests.
- [ ] Every verification box can fail. No unmeasured words like "fast" or "works well".
- [ ] Lists the files it may touch. PRs marked independent touch different files.

## Notes from intake
- [ ] Every item under "For the plan review" in `MANAGER.md` is settled by a named PR.

## Guard
- [ ] No PR fixes anything on the "Log only" list.
