# Lessons

<!-- core:lessons -->
Self-learned behavioral rules earned from real failures in this project — always loaded, binding, not advisory. When the user corrects me or I catch my own mistake, I MUST record the lesson here before continuing, say in my reply what I wrote, and it ships in the commit of the work that earned it. Each lesson MUST be one bullet: one reusable RFC 2119 rule and its anchor from the incident (the date, the issue if any, the concrete thing, the user's words) — the anchor is the pattern-match that lets a future session recognize the same failure taking shape, and a rule stripped of its anchor is easy to rationalize past. MUST NOT put a client's name or id, a credential, a private host or a personal detail in a lesson, even inside the user's quoted words: use a placeholder. Before adding one, MUST check for a lesson or topical rule that already covers it: a repeat means its rule was not precise enough, so sharpen its wording in place, show the old and new text in my reply, and MUST NOT stack another incident on the end. A settled lesson promotes down the layers (this file → topical or context rule → skill or wiki), leaving its one-sentence rule and a pointer here.
<!-- /core:lessons -->

Load Skill("rules") and run `/rules lessons` to review, consolidate and promote lessons.

## Versions

- Feature or fix work MUST NOT bump a plugin's version in its `plugin.json`; `/repo publish` bumps it in its own `chore(release)` commit. Anchor: 2026-12-10, #91 `/wip implement` set the work pane to `2026.12.1` in the feature change; `/repo submit` found that #82's fix left `plugin.json` alone and #83's release bumped it.

## Shell

- MUST read a file with the Read tool and change it with Edit or Write, never `sed` in any form, even where `bash-simplicity.md` or the auto-mode guidance allows it; every `grep`, a read-only one included, MUST be one plain literal pattern, with no `\|` alternation (not even two names), `-E` groups or escaped backticks: to find several names, run one grep per name or Read the file. Repeated 2026-12-17 (augur-formal survey): six greps of two to five `\|` names, caught on self-review. Anchor: 2026-12-10, #91, a four-expression `sed -i` renaming a Dafny predicate (the user: "sed is denied"), then a `grep` with eight `\|` alternatives and escaped backticks to find lines in a WIP (the user: "if you keep doing crazy commadn liek that I'm goign to deniy grep too").

- A shell argument that holds `$` MUST be in single quotes, and a script that rewrites files from its arguments MUST be checked with a search for the expanded text before anything else runs. Anchor: 2026-12-17, adopting augur-formal 2026.12.7, a scratch rewrite passed `"$0|RefId"` in double quotes, zsh expanded `$0` to `/bin/zsh`, and 13 calls in `WorkData.dfy` lost their arguments (restored by hand from an earlier grep).

## Proofs

- After resolving an `lsc regen` merge (`<file>.dfy.merged`), MUST verify the resolved `.dfy` before any other step: the three-way merge can repeat a generated declaration outside the conflict hunks, so clearing the markers is not enough. Anchor: 2026-12-17, adding `followStep`/`importStep` to `work-rules.ts`, the merged file declared `datatype ReportCheck` twice; found only when a later deliberate-break run failed to resolve.

- While working, MUST verify with `pnpm proofs`, which re-runs only the proofs whose files changed since they passed (augur-formal-verify's content-hash cache), and MAY check one lemma alone with `dafny verify --filter-symbol`; MUST NOT force a full re-run (`--no-cache`, or a hand-built `dafny verify` over every model) except to confirm a change to the proof setup itself. Reworded 2026-12-21, when `pnpm proofs` moved to augur-formal-verify. Anchor: 2026-12-18, the weekly-pace colour touched only `StatusLine.dfy`, `usage-rules.ts` and its link, each already green, and I then ran `pnpm proofs` over all seven proved files; the user: "Why are you running EVERY proof?"

- `/repo submit` and `/repo publish` MUST run every check `code-checks` on `wiki/Development.md` names (`quality, proofs, plugin:validate`) before the commit, never only the ones a just-run `/code quality` covered, even when the change touched no proved file. Anchor: 2026-12-20, PR #100 (the weekly `36%/35%` figure), `/repo submit` relied on the `/code quality` run just before it and never ran `pnpm proofs`; caught at `/repo publish`, whose pre-flight ran them green on the merged `main`.

## Asking

- MUST NOT end a turn, with or without a question, while work that does not need the user is undone, above all after the user said to work on until they are needed; a long session or a large context is not a reason to stop (the context is summarized). Before saying only the user's decisions remain, MUST check each open criterion against the code with a search (for a criterion like "no `Number` or `Date.parse`", the search for them), not against the notes of what was done; sharpened in `work-habits.md`. A review or comparison is undone until every document in its scope has been read in full: MUST NOT give a recommendation from a sample plus searches, and saying in the reply that only a sample was read does not make it done. Anchor: 2026-12-24, asked to study another team's 23 specs, I said I would read all of them, read six, searched the rest and recommended anyway (the user: "why didn; tyou do teh full resarch I asked for?"); the full read reversed one recommendation. Anchor: 2026-12-17, after the user said "I prefer you do what you can till you need me", a turn ended on a "mine" question with the model swaps, `cleanup-cli.ts`, `validate.ts`, the status line and `openapi-op-cli.ts` still undone (the user: "you had a long list of things you could be doing, did you do them all?"); later the same day a turn ended with no question and c3-c5, c7, c8 and c10 still open, because the session was long (the user: "Did you stop for a good reason?"); then a turn said everything left needed the user while c10 still had four `Number` calls and a `Date.parse` outside the two files waiting on the user, found only when searched for (the user: "Did you complete everything or stop short?").

- MUST NOT use the AskUserQuestion dialog (multiple-choice "survey" questions); ask in plain text as the last line of the reply, inside the TL;DR, with a recommendation, then stop. Anchor: 2026-11-23, shown the dialog, the user said "NEVER GIVE ME THESE SURVERY ASK ME QUETIONS".

## Choosing

- When options differ in correctness, MUST recommend the most correct one (the rule that holds for every input, the package's proved rule over a local one) and MUST NOT offer a cheaper "good enough" half-measure as the recommendation; a cost such as extra calls is stated, not traded against correctness. Anchor: 2026-12-17, after augur-formal's `UtilsPages` showed the Work pane's short-page paging was a named wrong fix, I recommended adding only a page cap to save one call per list; the user: "I always want the most correct code, we are already trying to achieve less wrong".

## Folder boundary

- A skill's text MUST be read from the base directory the Skill tool names, or from the repo's plugin source, never from the plugin cache; promoted to `work-habits.md` and the `rules` catalogue. Anchor: 2026-11-25, `/wip 64` read the `wip` skill's files from the plugin cache; the user: "there MUST be a better way to use the skill data than to read outside the folder".

## Issues

- When an issue's build work is merged, the PR MUST close it (`Closes #N`); a live check that a user runs later, elsewhere, MUST NOT keep it open, and MUST be named in the report instead. Anchor: 2026-11-25, #64 (simpleapps-seo) was merged and released with `Refs #64`, left open for a Semrush sign-in test; the user: "that is not a good enough reason to leave it open, if you are complete close it".

## Porting

- When porting a skill, MUST keep every rule about how to write instructions for Claude, and mark a surface-specific one with its surface instead of dropping it; only content that fits nowhere MAY be cut, and the cut is named in the report. Anchor: 2026-11-25, the `writing-style` port dropped the `ultrathink` section as "Claude Code-specific"; the user: "keep ultrathink".

## Docs

- When judging whether a site or page belongs in the docs, MUST weigh what it does for a newcomer (an index, a directory, a discovery entry point), not only whether its facts appear elsewhere; a hub that leads to the other endpoints MUST be named, with each step of the path it lays out and what each file it names can do, read from the file itself, not from its one-line label. Anchor: 2026-11-26, augur-api.info was left out of the augur-build README as "covered by augur.build"; the user: "it is an importnat hub for finding the other putlic APIs".
- A plugin's README MUST NOT document limits or workarounds for tools the team does not use (tmux is one of them). Anchor: 2026-11-25, the simpleapps-worktrees README listed a `claude -w --tmux` limit; the user: "we don't use tmux".

## Verifying

- Before stating what an API or connector returns, MUST read the code that builds the response (augur's `respondList`, the connector's `respond.ts`/`dispatch.ts`), not infer it from one tool result as the client displays it; when code reads it through a client (a mod's `$.mcp.call`), MUST also confirm which part that client hands on, as an MCP tool can return a text result and a separate `structuredContent` table with different fields and Claude Code passes on the table. Anchor: 2026-11-28, #76, I said the Augur API connector returns only a page count because `augur_list` showed `"total":1` for `limit 1`; the user: "Recheck the augur code, I think total and totalResults are the larger number"; #79 then read the text's envelope, but the mod gets the table, and Sync reported `site list: no rows` (#81).

- Before designing a lookup over the project's own data (a field that maps one record to another), MUST check that the live data carries that field, and MUST key a site's data by its `siteId`, the link between Basecamp, GitHub and the API. Anchor: 2026-12-10, #91 filed feedback items under "the hub whose `sites` lists the site", but no hub in `work/` set `sites`, so nothing would have been written; the user: "the hub should be named for the siteId ... the siteId is the link between everything".

## Reporting

- A `help` answer MUST fit on one screen: one line on what the skill does, one line per subcommand, and how to ask for more (settings, safeguards); MUST NOT list every setting, safeguard and surface; promoted to the shared Help block every skill ships, and wiki Skill-Authoring. Anchor: 2026-11-26, `/repo help` printed two tables, the repo's settings, the safeguards and a surface list; the user: "that help response was so incredibly long I do not think it was helpful".

- When asked before a commit whether a change works or resolves the problem, MUST answer about the code (does it do what was asked, for which inputs, what it cannot know until it runs live) and MUST NOT answer that it is not committed, released or installed: the user asks so they can commit, publish and test it on real work. Anchor: 2026-12-18, after the weekly and 5-hour pace colours, the user asked "does this resolve the problem?" and I led with "not yet in your status bar: not committed, not released"; the user: "I'm asking you PRE commit questions so that I can commit, publish and test on a real work situation".

- When asked what is left, MUST list only open work; MUST NOT mention items the user declined, dropped or retired. Anchor: 2026-11-25, a "what is left" report on the augur-skills migration WIP listed the unrotated OAuth secret and the retired files; the user: "don't mention the think that I have declien to move when I am asking what is left".
