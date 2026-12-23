# PROJECT.md review checklist

Inputs: `.kstack/intake.md` (what the user said), `docs/PROJECT.md` (what the manager wrote).

Each item exists because a real PROJECT.md failed it. Add a new item whenever a new kind of flaw gets through.

## Faithful to the user
- [ ] Everything the user asked for in `intake.md` is in `PROJECT.md`, in the MVP, later list or out of scope. Nothing is silently dropped.
- [ ] Every answer the user gave is reflected as given. Nothing is reworded into a different meaning.
- [ ] Anything in `PROJECT.md` the user never said (a limit, a number, a rule) is something the user approved in `intake.md`. Otherwise it is BLOCKING.

## Done and verification
- [ ] Every item in "Done" can fail. No "quickly", "about", "good", "clean" or other words without a number or an exact condition. Timing has a limit in seconds and says where it is measured.
- [ ] The check level is stated. Thorough is there only if the user asked for it or agreed to it.
- [ ] Every item in "Done" that belongs to a thorough part has a matching step in "How to verify".
- [ ] Every step in "How to verify" names a command, an input and an expected result, or a flow with an expected result.

## Inputs
- [ ] Every input the agents need (data, fixtures, test cases, source files) is either committed, or kept at a fixed path outside the repo that the code reads from an environment variable. Gitignored files inside the repo do not exist in the git worktrees that coding subagents work in.
- [ ] Secrets (API keys, tokens) are only in environment variables, and the file says who sets them and before which PR.
- [ ] Every input the user must supply says what it is and where it goes, and is already in place. Only an input that cannot exist yet may wait, and it names the PR before which it is needed.

## Scope and decisions
- [ ] No open questions remain anywhere. "Later", "TBD" or "to be decided" is a failure.
- [ ] Every MVP item is covered by "Done".
- [ ] Nothing in the MVP contradicts "Out of scope" or a decision.
- [ ] The deadline and hours per week can hold the MVP. If the hours look short, say so.

## Rabbit-hole guard
- [ ] Every "Must fix" item maps to something in "Done". Anything else is log only.
