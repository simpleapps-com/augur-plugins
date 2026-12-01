# Left

What is still open on one WIP, in two parts: the questions only the user can decide, then the work left. It prints and writes nothing, not even `last_reviewed`.

It is not a summary of the WIP. Everything already decided, done, declined, dropped or retired stays out: the user is asking what is left, not what happened.

## Steps

1. **Resolve the WIP.** `/wip left [file]` resolves `[file]` as `investigate` and `implement` do (`SKILL.md`); with none, the WIP for the current work as bare `/wip` finds it ([item.md](item.md), step 1). Nothing resolves, or several match: list them and ask.
2. **Read the whole WIP**, every section.
3. **Read the state**, each command separate, skipping any whose input is empty:
   - `git -C <repo> branch --show-current`, `git -C <repo> status --porcelain`, and `git -C <repo> diff --stat <default>` when on the WIP's branch, to see which Files to modify rows have changes;
   - `gh issue view <N> --repo <owner>/<repo> --json state,comments` for the WIP's GitHub issue, to see whether it is open and whether a comment newer than the WIP's own Comments asks something;
   - `gh pr view <pr> --repo <R> --json state,isDraft,reviewDecision,mergeStateStatus` when `pr` is set, else `gh pr list --repo <R> --head <branch> --json url,state` when `branch` is set.
4. **Find the questions waiting on the user** (below).
5. **Find the work left** (below).
6. **Report.**

## Waiting on you

A question belongs here only when all three hold:

- **It needs the user.** A choice of scope, behaviour, priority, wording a client reads, or a trade-off; or a fact only they or the client can supply. A question the agent can settle by reading, searching or running something is not one: it is work left, or it is settled before reporting.
- **It is undecided.** No answer recorded anywhere: not in Analysis, Implementation (assumptions, deviations), a later comment, the source, or this session. An assumption the agent recorded and acted on is decided unless the WIP marks it as needing the user's confirmation.
- **It is not closed.** Not declined, dropped, retired, deferred by the user, or marked out of scope by them.

Where they come from: Implementation > Open questions; unticked criteria whose reason is "needs a decision" or "blocked" on the user or client; Analysis risks or alternatives left for the user to pick; questions in a newer issue or Basecamp comment. When it is unclear whether a question was settled, list it and say where it was last discussed; MUST NOT guess either way.

Each question MUST give the user enough to decide without opening the WIP, in a short paragraph or a few bullets, never a two- or three-word label:

- **The question**, as a full sentence.
- **Why it matters:** what it changes or blocks, and which criterion or file it touches.
- **The options**, each with its consequence (what it costs, what it risks, what it rules out). One option and a yes or no, when that is all there is.
- **The recommendation**, and the reason for it in one line; or "no recommendation" and what would settle it.
- **If left open:** what waits on it, or "nothing blocks; it can wait".

Order them by what they block, the most blocking first.

## Work left

Only what is not done:

- **Criteria:** each unticked criterion, with its reason from Implementation > Open questions, except those the user declined or ruled out of scope. A criterion waiting on a question above names that question instead of repeating it.
- **Files:** Files to modify rows with no change in the diff, with the change each still needs.
- **Shipping:** the next state the work has to reach, only when it has not reached it: uncommitted changes; no PR; PR draft, failing, conflicting or awaiting review; PR merged but the issue still open (left for `process`).
- **Status:** `open` with no Research or Analysis: investigation has not run.

MUST NOT list ticked criteria, finished files, recorded decisions, the history of the work, or anything the user declined, dropped or retired.

## Report

```
## <WIP title> (<file>), <status>

### Waiting on you (N)
1. <the question, as a sentence>
   <why it matters>
   - <option>: <consequence>
   - <option>: <consequence>
   Recommendation: <option>, because <reason>.
   If left open: <what waits>.

### Work left (N)
- <criterion or file or shipping step>: <what remains and why>
```

- An empty section is one line: "Nothing waiting on you." or "No work left." Both empty: say the WIP looks finished and whether `process` would mark it shipped.
- A command that failed (no `gh`, no network): name it, and report from the WIP alone.
- MUST NOT suggest the next command, and MUST NOT answer a question on the user's behalf.
