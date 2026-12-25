# `/rules lessons`

## Does

Keeps a project's lessons sharp and cheap. The always-loaded `lessons` core ([core/lessons.md](core/lessons.md)) makes the agent fix the cause of a mistake the moment it is found, and record a lesson only when nothing else can hold the fix; this subcommand holds the rest of the method: how to find the cause, how a lesson is written and filed, and how lessons are reviewed, consolidated and moved to where they belong so the always-loaded file stays small. Run as `/rules lessons` to review the project's lessons; load it while recording one to file it well.

## Reads

`<rules>/lessons.md`, every other file in `<rules>` (topical and `paths` rules a lesson may belong in), `<claude-md>`, and the wiki's page list.

## Finding the cause

Ask what led to the mistake, and what let it through, until the answer is something that can be changed. "The agent did it wrong" is not a cause while a page, a rule or a check could have stopped it.

| The cause | The fix goes in |
|---|---|
| The project's steps, settings or facts are wrong or missing (a deployment that failed on a wrong step) | The wiki page that holds them |
| A skill's instructions are wrong or missing | The skill; from another project, an issue (`/rules file`) |
| A program could have caught it | A spec, a test or a check |
| A rule is unclear, too narrow, or contradicted by another | That rule |
| None of these: the agent's own judgement | A lesson |

When the fix is in, no lesson is written: a lesson beside a corrected page is a second copy that can go stale, and beside a page left wrong it is a contradiction.

## Writing a lesson

`- When <situation>, MUST <do this>. Why: <the intention it protects>. (<YYYY-MM-DD>[, <issue or PR>])`

- **When** is wide enough to recognise the situation when it looks different.
- **Why** is what is being protected, not what went wrong. It lets the agent decide the cases that the rule does not name. It comes from the user or a source; when it is not known, ask.
- **No incident and no quote.** One example is read as the only case. The story goes in the commit message, in plain words.
- **Test it** before saving: it would have stopped this mistake, and the same mistake in another form.
- **The date** comes from the machine's `date`.
- **File it** under the `##` heading that fits (for example Decisions, Git, Verification, Reading the user, Scope); start a heading, named for the topic, when none does.
- **Private values** include customer values too. Where the project has a banned-strings list, check the file as `SKILL.md` "Nothing private" says.
- **Not a lesson:** a one-off preference for the task in hand, or a fact about the project; those go to the wiki or `CLAUDE.md`.

## Steps (`/rules lessons`)

0. **No lessons:** no `<rules>/lessons.md`, or no lessons below its core: say so, offer `/rules write lessons` if the file is missing, and stop.
1. **Cost.** Words and estimated tokens of `lessons.md`, and how many lessons each heading holds.
2. **Review** every lesson:

   | Finding | Proposal |
   |---------|----------|
   | **Cause not fixed** | The fix, in the place that "Finding the cause" names; the lesson goes once the fix is in |
   | **Repeated** | Two lessons for one failure: one lesson, worded to cover both |
   | **Several rules in one** | A bullet per rule, each with its own why |
   | **Incident or quote** | The same lesson without it; what it showed goes into the when or the why |
   | **No why, or no rule** | The missing part. A why that is inferred is marked, for the user to confirm; a story with no `MUST`/`SHOULD` becomes a rule, or is left for the user to decide |
   | **Not a lesson** | Its place in the wiki or `CLAUDE.md` |
   | **Misfiled** | The heading it belongs under |
   | **Private** | A placeholder in place of the value; name the lesson, never repeat the value. If the file is committed, say the value stays in git history |
   | **Settled** | Promotion, below |
   | **General** | A lesson with nothing project-specific in it, or one that keeps recurring against a core's wording: offer it upstream as a new rule or a change (`SKILL.md` "Sending a rule upstream"); the lesson stays here meanwhile |

3. **Promote** what has settled: lessons whose date is old and that this review does not change, especially several on one topic (a judgement from the dates; say so). Each goes one layer down, the whole bullet, and leaves `lessons.md`; a pointer stays only when nothing else loaded in every session leads there:
   - **A topical rule** (`<rules>/<topic>.md`) for lessons that hold every prompt. The lessons rule itself stays untouched, and rules grouped by topic are easier for a person to review.
   - **A context rule**, a topical rule with `paths` frontmatter, for lessons about particular files or areas. It loads only when a matching file is read or edited, so it costs nothing elsewhere:

     ```markdown
     ---
     paths:
       - "src/proofs/**"
     ---
     # Proofs
     ```

   - **A skill or wiki page** for detail that only matters when the work comes up; the rule keeps the must and names it. Those are outside `<rules>`, so `lessons` drafts the text and names the place; the lesson stays whole in `lessons.md` until the user confirms it landed.

   Behavioural lessons that are not about any files (how to answer, when to stop, when to ask) cannot take `paths`: they stay in `lessons.md` or a topical rule.
4. **Propose.** Show each change as the lesson's current text and its replacement, the new or changed rule files, and the always-loaded total before and after. A consolidation never drops a rule: its wording may change, its meaning may not narrow. Then wait for a yes.
5. **Write** exactly what was approved, then re-read it: every pointer resolves, the core paragraph is unchanged, and every bullet present before the run is in the report with where it now is.

## Safeguards

`SKILL.md`'s safeguards apply: the review writes only after a yes (recording one lesson under the core is the one exception), no git, nothing private. A lesson is never deleted outright; it is merged, moved, promoted, or replaced by the fix of its cause, and the report says where each one went.

## Report

What was consolidated, moved and promoted (each lesson by its first words, and where it went), the always-loaded total before and after, and any lesson left for the user to decide.
