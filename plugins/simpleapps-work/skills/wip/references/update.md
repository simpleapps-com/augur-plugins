# Update

Brings one WIP into line with the work as it stands now, so that a new session can rely on it. It changes only the WIP file: no code, no other WIP, no post. What is new in the source item is bare `/wip`'s job ([item.md](item.md)); here the item is only read.

## Steps

1. **Resolve the WIP.** `/wip update [file]` resolves `[file]` as `left` does; with none, the WIP for the current work as bare `/wip` finds it ([item.md](item.md), step 1). Nothing resolves, or several match: list them and ask.
2. **Read the whole WIP**, every section.
3. **Read the state**, each command separate, skipping any whose input is empty:
   - `git -C <repo> branch --show-current`, `git -C <repo> status --porcelain`, and `git -C <repo> diff <default>` (committed work on the branch and uncommitted changes); a new file is in `status` only, so read it;
   - `gh issue view <N> --repo <owner>/<repo> --json state,body,comments` for the WIP's GitHub issue, or the connector's read tool for a Basecamp item;
   - `gh pr view <pr> --repo <R> --json state,mergedAt,headRefName` when `pr` is set, else `gh pr list --repo <R> --head <branch> --json url,state` when the branch belongs to this WIP ([implement.md](implement.md), step 1).
   - what was done and decided in this session.
4. **Compare** each statement about the present state with what was read: what is open, done, waiting, or not yet checked; which files changed; where one section says something another contradicts. Uncommitted changes that belong to other work are not this WIP's: leave them out and report them.
5. **Correct** what the evidence shows is outdated (below), in one write, and bump `last_reviewed`. Nothing outdated: write nothing, and say so.

## What it corrects

- **Notes** in Research, Analysis and Implementation that describe the present and are no longer true: rewrite them to what is true now, and only those. A note that records what was found or done on a date is history and stays.
- **Reasons** on unticked criteria, in Implementation > Open questions or beside the criterion: to what holds it open now. A question that has since been answered moves out of Open questions, with its answer and date, in plain words and never as a quote from a chat.
- **Ticks:** tick a criterion only when this run can name the evidence: the file and change, or a command's output seen in this session. A WIP's own note that something passed is not evidence. A check that has not been run stays unticked with that as its reason; MUST NOT run the project's scripts here.
- **Files to modify:** add each changed file that is missing, and correct a row whose change turned out different. A planned file with no change yet stays.
- **Goal:** rebuild it from the criteria ([schema.md](schema.md#goal)).
- **`branch` and `pr`**, when empty and known.

## What it keeps

- MUST NOT reword, delete or untick a criterion ([schema.md](schema.md#acceptance-criteria)). A ticked one that the evidence contradicts is reported.
- MUST NOT change a recorded decision, or anything the user wrote. When it is unclear who wrote a note, treat it as the user's. One that looks wrong is reported, with what contradicts it.
- MUST NOT change Source, Problem, Attachments, Comments, `status`, `shipped_at` or `disposition`. A merged PR or a closed issue is left for `process`; a new comment or an edited body is left for bare `/wip`. Report each.
- MUST NOT write a guess: a statement that could not be checked stays, and is reported as unchecked.

## Report

- Each correction: the section, what it said, what it says now, and the evidence.
- Criteria ticked, and each one still open with its reason.
- What looks wrong but was left for the user, and what could not be checked, including a command that failed.
