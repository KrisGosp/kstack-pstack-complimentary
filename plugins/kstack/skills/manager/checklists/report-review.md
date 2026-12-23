# PR report review checklist

For thorough PRs only. A light PR is not reviewed by an agent.

Inputs: `docs/PROJECT.md`, the PR's section in `docs/PLAN.md`, `docs/reports/<pr>.md`, and the PR's branch.

Do not trust the report. Check the real behaviour, with the PR's own boxes. Do not write extra test scripts, random walks or deliberately broken builds.

## The bar
- [ ] You ran every verification box of the PR yourself, once, on the PR's branch, and each one passed. A box you could not run is BLOCKING (INCONCLUSIVE).
- [ ] Every claim in the report that a box passed has evidence: a command with its output, a screenshot path, or a log. A claim without evidence is BLOCKING.
- [ ] The PR's boxes in `PLAN.md` are ticked only where they really pass.

## Decisions
- [ ] Every decision in section 6 of `PROJECT.md` that this PR's code touches is checked by a test that ran. A decision with no test is BLOCKING.

## Scope
- [ ] The diff touches only the files the PR lists, or the report explains why.
- [ ] Nothing out of scope or on the "Log only" list was built.
- [ ] Nothing on the "Must fix" list in `PROJECT.md` was broken by this PR.

## Follow-up
- [ ] Problems found but not fixed are listed in the report, with where they are.
