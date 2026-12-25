# WIP schema

## Contents

- [File name](#file-name)
- [Frontmatter](#frontmatter)
- [Status lifecycle](#status-lifecycle)
- [Sections](#sections)
- [Acceptance criteria](#acceptance-criteria)
- [Goal](#goal)
- [Attachments](#attachments)
- [What never goes in a WIP](#what-never-goes-in-a-wip)

## File name

- From a GitHub issue: `GH<N>-<slug>.md`. From a Basecamp item: `BC<id>-<slug>.md`. Freeform: `<slug>.md`, no prefix. Work implemented with no WIP: `impl-<slug>.md`.
- `<slug>`: the title lower-cased, every run of other characters turned into one hyphen, trimmed of hyphens, cut at the last whole word within 50 characters.

## Frontmatter

Every WIP starts with this block. A file without it is not a WIP, except when `process` migrates it.

```yaml
---
issue: https://github.com/<owner>/<repo>/issues/<N>
branch:
status: open
created: 2026-11-23
last_reviewed: 2026-11-23
shipped_at:
pr:
disposition:
wiki_candidates:
---
```

| Field | Values | Written by |
|-------|--------|------------|
| `issue` | GitHub or Basecamp URL; empty when freeform | creating |
| `branch` | The work branch, recorded read-only whenever the current branch is not `<default>` | bare `/wip`, `implement`, `update`, `process` |
| `status` | `open`, `in-progress`, `shipped`, `abandoned` | see the lifecycle |
| `created` | ISO date; never changes | creating |
| `last_reviewed` | ISO date | every run that changes the WIP, or where the user confirms it is still active (not `triage`, which only reads) |
| `shipped_at` | ISO date (the date part of a timestamp): the PR's merge date, the issue's close date, or the day abandoned | `process`, once |
| `pr` | PR URL, or a commit SHA | bare `/wip`, `implement`, `update`, `process` |
| `disposition` | `keep`, `promote`, `delete`, or empty (not decided) | the user, or `process` on their answer |
| `wiki_candidates` | Comma-separated wiki page names | the user, or `process` drafting a promotion |

MUST NOT invent values: leave a field empty until a run knows it.

## Status lifecycle

```
open ──┬─▶ in-progress ──▶ shipped ──▶ kept wip-retention days ──▶ deleted or promoted
       └─▶ abandoned ─────────────────▶ kept wip-retention days ──▶ deleted or promoted
```

- `open`: created, no work yet.
- `in-progress`: set by `investigate` or `implement` when they start.
- `shipped`: set by `process` when it finds the work merged ([process.md](process.md)), or by the user.
- `abandoned`: set by the user, or by `process` on the user's answer.

`open` and `in-progress` WIPs are never deleted automatically.

## Sections

In this order; a section with nothing in it may be left out, except Acceptance criteria and Goal.

```
# <GH #N | BC #id | title>: <title>
## Source            links, cross-references (the GitHub issue a Basecamp item tracks, or the reverse)
## Problem           the request, in full
## Acceptance criteria
## Goal              the /goal command built from the criteria (below)
## Attachments       one entry per attachment (below)
## Comments          each comment: author, date, text
## Research          investigate
## Analysis          root cause, approach, alternatives, risks
## Implementation    implement: changes made, assumptions, deviations, open questions
## Files to modify   a table: file, change
```

## Acceptance criteria

Each criterion is a `- [ ]` line, written before the work so the work can be checked against it:

- **Observable:** an outcome someone can check ("the contact page shows 555-1234"), not a task ("update the phone").
- **Sourced:** ends `_(source: body)_`, `_(source: title)_` or `_(source: comment <author> <date>)_`, or `_(inferred)_` for what the request clearly implies. Inferred means implied, not gold-plating.
- **Provable in a conversation:** met by something Claude can show in its output (a command's output, a test result, a page fetched, a file excerpt, a diff), so the [Goal](#goal) check can judge it. One that only a person can judge (a client's sign-off, a look-and-feel call) is still written, with `_(manual)_` after its source tag, and is left out of the Goal.
- **Proportional:** a one-line request gets one criterion.
- **Permanent:** MUST NOT be reworded, deleted, or unticked once written. A criterion that turns out wrong, impossible or out of scope stays, with the reason under Analysis > Risks.
- **Ownership:** creating writes the explicit ones from the source; `investigate` adds inferred ones; `implement` ticks only what it can point to in the diff, and copies each unticked one to Implementation > Open questions with the reason; `update` ticks on the same terms and keeps those reasons current.

An unticked box is a visible omission; ticking one that was not earned is a false statement the user will read. A WIP from an issue or Basecamp item MUST have the section; a freeform WIP SHOULD, from the user's stated goal.

## Goal

The Goal section holds a ready-to-run Claude Code [`/goal`](https://code.claude.com/docs/en/goal.md) command built from the acceptance criteria, so the WIP can be handed to the goal loop at any time by pasting it. A WIP with Acceptance criteria MUST have a Goal section that matches them: every write that adds, ticks or marks a criterion rewrites the Goal in the same write. It is derived, never edited by hand.

The goal page sets the limits this format meets: a condition is "up to 4,000 characters"; after each turn a small model checks it against the conversation and "doesn't run commands or read files independently"; and no turn, time or cost cap is built in, so the condition carries its own.

Format, one fenced `text` block:

```text
/goal Every criterion below, from wip/<file>, is met: each shown in this conversation by evidence (a command's output, a test result, a page fetched, or the diff that meets it) and ticked in wip/<file> by /wip implement. Stop early when a criterion needs the user's decision, once it is recorded under Implementation > Open questions, or after 20 turns.
1. <unticked criterion, word for word, without its source tag>
2. <...>
```

- **Only the unticked criteria that are not `_(manual)_`**, in file order, word for word, without the `_(source: ...)_`, `_(inferred)_` or `_(manual)_` tag. Ticked ones are left out: the check reads only the current conversation, so evidence from an earlier session cannot prove them.
- **`<file>`** is the WIP's path relative to the project folder (`wip/GH42-fix-cart.md`, or under `wip-dir`).
- **At most 4,000 characters**, from `/goal` to the end of the last criterion. When the criteria do not fit, list as many as fit, in order, and add a line below the block: `<N> more criteria join the goal once these are ticked.`
- **Manual criteria** that are unticked go in a line below the block: `Checked by a person, not the goal: <criterion>; <criterion>.`
- **Nothing left for the goal** (every criterion ticked or manual): the block is replaced with `No goal: every criterion is ticked or checked by a person.`
- `/goal` runs in Claude Code only; in chat the section is still written, as text to paste later.

## Attachments

A WIP created or refreshed from a Basecamp item MUST include every attachment on the item and on every comment:

1. Download each with the Basecamp connector's attachment tool, where it has one; the content comes back in the result, nothing is saved. Without one, record each attachment's name and link and say it could not be read.
2. Write a summary from what was seen, so a later reader need not download it again: for an image, the visible state, error text, highlighted areas and before/after; for a PDF or document, its key facts; for a spreadsheet, the columns and sample rows.
3. A linked document the tool cannot read (such as a Google Doc): record the link and that it was not readable.
4. A failed download: retry once, then record the failure with the attachment's id. MUST NOT drop it silently, and MUST NOT list an attachment by file name alone.

Entry format:

```
### <file name> (<type>)
- ID: <id>
- Link: <the item's web link>
- Summary: <what was seen>
```

A refresh downloads and summarises only attachments whose id is not already in the section.

## What never goes in a WIP

- Secrets, tokens, credentials.
- The raw content of an attachment (the summary and the link go in).
- Final documentation (that belongs in the wiki) or production code (the repo).
