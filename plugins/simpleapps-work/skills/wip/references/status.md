# Status

A quick summary of one WIP: what is complete and what is still open. It prints and writes nothing, not even `last_reviewed`. `left` ([left.md](left.md)) covers only what is open, with each question described well enough to decide; `status` shows both sides, one line each.

## Steps

1. **Resolve the WIP** as `left` does ([left.md](left.md), step 1).
2. **Read the whole WIP**, every section.
3. **Read the state**, as `left` does ([left.md](left.md), step 3).
4. **Report.**

## Report

```
## <WIP title> (<file>), <status>
<one sentence: where the work stands>

### Complete (<ticked> of <total> criteria)
- <what is done, in a few words>

### Open (N)
- <what is not done>: <the reason, in a few words>
- Waiting on you: <the question, in one sentence>

Shipping: <not committed | committed, no PR | PR open | PR merged | released, when known>
```

- It MUST fit on one screen: at most about ten lines a section, each item on one line. SHOULD group related criteria rather than list each one; the count in the heading is always exact.
- **Complete** comes from the ticked criteria, and from work recorded under Implementation that no criterion covers. **Open** is what `left` finds, shortened: unticked criteria, planned files with no change, and undecided questions. An unticked criterion MUST NOT be left out or counted as complete. Work the user declined or dropped appears in neither.
- A ticked criterion is reported as the WIP records it; `status` runs no check again. When the WIP and what was read disagree (a tick with no matching change, a note that a later section contradicts), say so in one line and MUST NOT correct it here.
- An empty section is one line: "Nothing complete yet." or "Nothing open."
- A command that failed (no `gh`, no network): name it, and report from the WIP alone.
- MUST NOT suggest the next command.
