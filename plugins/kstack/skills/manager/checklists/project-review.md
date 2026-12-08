# PROJECT.md review checklist

You are a fresh reviewer. You did not write this file. Read `docs/PROJECT.md` and check every item. For each failure, give the line, what is wrong, and a concrete fix. If all pass, say PASS.

Each item exists because a real PROJECT.md failed it. Add a new item whenever a new kind of flaw gets through.

## Done and verification
- [ ] Every item in "Done" can fail. No "quickly", "about", "good", "clean" or other words without a number or an exact condition. Timing has a limit in seconds and says where it is measured.
- [ ] Every item in "Done" has a matching step in "How to verify" that checks it.
- [ ] Every step in "How to verify" names a command, an input and an expected result, or a flow with an expected result.

## Inputs
- [ ] Every input the agents need (data, fixtures, test cases, source files) is either committed, or kept at a fixed path outside the repo that the code reads from an environment variable. Gitignored files inside the repo do not exist in the git worktrees that coding subagents work in.
- [ ] Secrets (API keys, tokens) are only in environment variables, and the file says who sets them and before which PR.
- [ ] Every input the user must supply says what it is, where it goes, and before which PR it must be in place.

## Scope and decisions
- [ ] No open questions remain anywhere. "Later", "TBD" or "to be decided" is a failure.
- [ ] Every MVP item is covered by "Done" or "How to verify".
- [ ] Nothing in the MVP contradicts "Out of scope" or a decision.
- [ ] The deadline and hours per week can hold the MVP. If the hours look short, say so.

## Rabbit-hole guard
- [ ] Every "Must fix" item maps to something in "Done". Anything else is log only.
