---
id: SPD-1
version: 2026.12.5
updated_at: 2026-12-26T17:55:59Z
status: approved
approved_by: person
depends_on:
---

# SPD-1: What a spec is

A spec says what must be true, as numbered rules in plain English. This one says it about specs, so it is the first spec and it is checked by the checker made from it.

The key words are RFC 2119's, read as RFC 8174 reads them: "The words have the meanings specified herein only when they are in all capitals."

## The front matter

| Field | Value |
|-------|-------|
| `id` | The spec's id, `<prefix>-<number>` |
| `version` | The version of this text |
| `updated_at` | When it last changed, an RFC 3339 date and time |
| `status` | `draft`, `approved` or `retired` |
| `approved_by` | Who gave it that status: `person` or `tool`; empty in a draft |
| `depends_on` | The specs it depends on, `<id>@<version>`, with commas between; may be empty |

| Status | Means |
|--------|-------|
| `draft` | Being written; not agreed yet |
| `approved` | Agreed, and in force |
| `retired` | No longer wanted. The file stays, so its id is never given to another spec and old references still lead somewhere. No system is judged by its rules |

A spec **depends on** another when it uses that spec's rules or terms, so a change there can change what it means. It only **mentions** another when it names it, to point a reader there or to say what it leaves out. A mention is plain text: it pins no version and holds nothing up. The SPD specs apply to every spec (SPD-1-21), so they are not listed for that alone.

A spec is found by its id: in the folder of the spec that names it, or else anywhere in the same git repo. So specs can sit beside the code they are about.

## The parts of a rule

- **The heading**, `### <spec id>-<number> <name>`, at any level, with ` (retired)` after it once the rule is retired. The number and the spec's id make the rule's id, `SPD-1-14`, which never changes; the name may.
- **The rule**: the first paragraph, one sentence.
- **What is said about it**: a list, each line `- **<label>:** <text>`, with these labels and no others.
- **The examples**: a `json` code block with one `good` and one `broken` example. For a rule checked by proof, its keys are the parameters of the rule's predicate in the model. Its values are strings, whole numbers, true or false, and lists of these.
- **Notes**, if any: every other paragraph. They explain; they are not part of the rule.

| Label | Says |
|-------|------|
| Applies to | Which cases the rule is about |
| Reason | Why the rule is there |
| Proof | How far the proof reaches: what the rule's predicate decides |
| Proof, by lemma | Lemmas of the repo's own models that prove the rule, each as `` `<module>.<lemma>` `` between backticks, and what they show |
| Proof, not built yet | The same as Proof, for a proof that is still to be written. The model has no predicate for the rule, and every report says so. Only a draft may have one (SPD-1-27) |
| Review | What the proof leaves for a person to check, or `Nothing.` It is never the only check (SPD-1-27) |
| Broken case | Optional: the name of a lemma in the model that shows what goes wrong when the rule is broken |

A rule with a Proof line has a predicate in the model, and a rule with none has no predicate. A lemma named as a broken case is in the model. The generator refuses a spec and a model that differ on either.

Proof, by lemma is for a rule about code that is already proved: the lemma is the proof, so a predicate would only repeat it. The rule needs no predicate and no facts, and its examples only explain it. The checker sees that the lemma is there and does not run the prover, so every report lists the rule as proved at the gate, never as met. The gate is whatever runs the repo's proofs.

## Guidance

A rule is something a program can decide. What only a person can judge is **guidance**, and not a rule. It goes under the heading `## Guidance`, after the rules, with no number and no key word in capitals. It has no verdict, and no report counts it.

A rule nobody can prove is made measurable, moved to guidance, or excused from SPD-1-27 by the owner of the spec.

## The JSON file

`<spec id>.json` sits beside the spec. Each of these sections is an object keyed by the full rule id:

| Section | Holds, for each rule |
|---------|----------------------|
| `examples` | `{ "good": [...], "broken": [...] }`: extra examples, in the same form as the spec's |
| `bugs` | A list of `{ "found": "...", "settled": "..." }`: each place where the real system, or the spec, was found wrong, and how that was settled |
| `excuses` | One text: why the rule does not hold here. The rule may be one of this spec's, or one of SPD-1's. For a rule judged by subject, the texts of the subjects excused, `{ "<subject>": "..." }`, in place of one text for them all |

A spec that links outside pages also has the section `links`. It is keyed by the page's address, without any `#` part, and holds the day the page was last read in full, `YYYY-MM-DD` (SPD-1-34).

| `settled` | Means |
|-----------|-------|
| `fixed` | The system was changed to follow the rule |
| `issue <link or number>` | The system is wrong, and an issue is open to fix it |
| `excused` | The system stays as it is, and the rule has an excuse |
| `spec corrected` | The system was right, and the spec was changed |

## Levels and `excuse`

RFC 2119 gives no reason that excuses a MUST: it is "an absolute requirement of the specification." `excuse` is an addition of this spec. An excused rule is still not met, and is never reported as met.

An excuse is not the same as a limit on where a rule applies. "Applies to" leaves out a kind of case the rule was never meant for. An excuse is for a case the rule is meant for, that breaks it for a stated reason.

The SPD specs are the defaults for every spec. A spec overrides a SHOULD by doing something else, and a MUST by an excuse, one rule at a time. Four rules cannot be excused: see SPD-1-22.

| The rule | Holds | Does not hold | Does not hold, excused | Holds, still excused |
|----------|-------|---------------|------------------------|----------------------|
| MUST, MUST NOT | met | blocks | excused: mentioned, does not block | stale excuse: mentioned |
| SHOULD, SHOULD NOT | met | quiet: verbose mode only | quiet | stale excuse |
| MAY | free | free | stale excuse | stale excuse |

| Level | What its proof shows |
|-------|----------------------|
| MUST, MUST NOT, SHOULD, SHOULD NOT | Every good example meets the rule, and every broken one does not |
| MAY | The same, and that every choice it leaves open conforms (the model's `R<n>EveryChoice`) |

A rule can be judged by **subject**: each of the things the rule is about, whatever they are. Each subject then gets a verdict of its own from the table, and an excuse for one leaves the others held to the rule. An excuse for a subject that has no facts is a stale one.

A rule with no proof, which only an excuse from SPD-1-27 allows, gets no verdict from the checker. Every report lists it as left to a person.

## Rules

### SPD-1-1 A spec is a Markdown file

A spec MUST be a Markdown file that starts with YAML front matter.

- **Applies to:** every spec.
- **Reason:** people read the text, and tools read the front matter, from one file.
- **Proof:** the file's name ends in `.md`, and its first lines are a closed front matter block.
- **Review:** Nothing.

```json
{
  "good": { "fileName": "SPD-1.md", "frontMatter": true },
  "broken": { "fileName": "SPD-1.md", "frontMatter": false }
}
```

### SPD-1-2 A spec has an id, and its file is named by it

A spec's id MUST be its prefix, a hyphen and its number, and its file is named by that id.

- **Applies to:** every spec.
- **Reason:** a reference to a spec leads to its file with nothing to look up.
- **Proof:** the form of the id, and that the file's name is the id.
- **Review:** that the prefix belongs to whoever writes these specs.

```json
{
  "good": { "id": "SPD-1", "fileName": "SPD-1.md" },
  "broken": { "id": "SPD-1", "fileName": "first.md" }
}
```

A prefix is one part or more, with a hyphen between two: `ABC`, or `ABC-WEB`. A part is capital letters and digits, a letter first. So an id reads one way only: `ABC-WEB-1` is a spec, and `ABC-1-4` a rule of `ABC-1`.

Whoever writes a set of specs chooses its prefix. A further part is for a set of specs within that set. What it stands for is for whoever writes them to say. It shows whose the spec is, not what it uses: that is `depends_on`.

### SPD-1-3 A spec has a version

A spec MUST have a version.

- **Applies to:** every spec, drafts included.
- **Reason:** without one, nobody can say which text was checked, approved or depended on.
- **Proof:** the field holds a text that is not blank.
- **Review:** Nothing.

```json
{
  "good": { "version": "2026.12.1" },
  "broken": { "version": "" }
}
```

### SPD-1-4 A version is a CalVer by default

A version SHOULD be a CalVer, `YYYY.M.N`.

- **Applies to:** every spec's version.
- **Reason:** a date says how old a text is, and needs no judgement about how large a change was.
- **Proof:** the form of the version.
- **Review:** Nothing.

```json
{
  "good": { "version": "2026.12.1" },
  "broken": { "version": "1.4.0" }
}
```

[CalVer](https://calver.org) is the default. The choice of scheme belongs to whoever owns the spec: another one, such as [SemVer](https://semver.org/spec/v2.0.0.html) (`1.4.0`), never holds the spec up, and only verbose mode mentions it. Having a version is not a choice: that is SPD-1-3.

### SPD-1-5 A spec says when it was updated

A spec MUST say when it was last updated, as an RFC 3339 date and time.

- **Applies to:** every spec.
- **Reason:** two people in different places read the same moment, whatever version scheme is used.
- **Proof:** the field is a valid RFC 3339 date and time.
- **Review:** that it is the time of the last change.

```json
{
  "good": { "updatedAt": "1985-04-12T23:20:50.52Z" },
  "broken": { "updatedAt": "1985-04-12 23:20:50Z" }
}
```

The good example is RFC 3339's own.

### SPD-1-6 A spec has one of three statuses

A spec's status MUST be `draft`, `approved` or `retired`.

- **Applies to:** every spec.
- **Reason:** a reader and a tool must both know whether a spec is in force.
- **Proof:** the field is one of the three words.
- **Review:** Nothing.

```json
{
  "good": { "status": "draft" },
  "broken": { "status": "final" }
}
```

### SPD-1-7 A rule number is used once

Two rules of a spec MUST NOT have the same number.

- **Applies to:** every rule of a spec, retired ones included.
- **Reason:** a reference to a rule leads to one rule.
- **Proof:** no number is repeated, and each is 1 or more.
- **Review:** Nothing.

```json
{
  "good": { "numbers": [1, 2, 3] },
  "broken": { "numbers": [1, 2, 1] }
}
```

### SPD-1-8 A rule number is never reused

A rule number MUST NOT be reused, so a rule that is no longer wanted stays in the spec, marked retired.

- **Applies to:** every rule an earlier copy of the spec had.
- **Reason:** code, bugs and other specs name rules by number, and would come to name a different rule.
- **Proof:** compared with an earlier copy, no number is gone and no retired rule is back.
- **Review:** that no number's wording was replaced by an unrelated rule.

```json
{
  "good": { "before": [1, 2], "retiredBefore": [1], "now": [1, 2, 3], "retiredNow": [1] },
  "broken": { "before": [1, 2], "retiredBefore": [1], "now": [1, 2], "retiredNow": [] }
}
```

### SPD-1-9 A rule has one key word

A rule MUST state exactly one RFC 2119 key word.

- **Applies to:** the sentence of every rule, retired ones included.
- **Reason:** the key word decides what a failure means, and two of them make two rules that can fail apart.
- **Proof:** the sentence holds one key word in capitals.
- **Review:** that the sentence states one demand and not several.

```json
{
  "good": { "text": "It MUST run." },
  "broken": { "text": "It runs." }
}
```

### SPD-1-10 A rule has a good and a broken example

A rule MUST have at least one good example and one broken example.

- **Applies to:** every rule in use.
- **Reason:** examples show what the words mean at the edge, and each one tests the rule's predicate.
- **Proof:** the number of each. For a rule checked by proof, each example is also proved to be on its side.
- **Review:** that the examples are real cases, near the edge.

```json
{
  "good": { "good": 1, "broken": 1 },
  "broken": { "good": 1, "broken": 0 }
}
```

### SPD-1-11 A spec has a JSON file beside it

A spec MUST have its JSON file beside it, with the sections `examples`, `bugs` and `excuses`, each listing only rules that exist.

- **Applies to:** every spec.
- **Reason:** the spec stays short to read, and an entry for a rule that does not exist is seen.
- **Proof:** the three sections are there, and every rule listed is known.
- **Review:** Nothing.

```json
{
  "good": {
    "sections": ["examples", "bugs", "excuses"],
    "listed": ["SPD-1-4"],
    "known": ["SPD-1-3", "SPD-1-4"]
  },
  "broken": {
    "sections": ["examples", "bugs", "excuses"],
    "listed": ["SPD-1-99"],
    "known": ["SPD-1-3", "SPD-1-4"]
  }
}
```

A rule is known when it is in this spec, in a spec it depends on, or in SPD-1.

### SPD-1-12 An approved spec depends only on approved specs

An approved spec MUST depend only on approved specs.

- **Applies to:** every approved spec.
- **Reason:** nobody has agreed to a rule whose terms can still change.
- **Proof:** the status of each spec it depends on.
- **Review:** Nothing.
- **Broken case:** `ARetiredSpecHoldsUpWhatDependsOnIt`

```json
{
  "good": { "status": "approved", "dependencies": ["approved"] },
  "broken": { "status": "approved", "dependencies": ["approved", "draft"] }
}
```

So retiring a spec holds up every approved spec that depends on it, until each has dropped or replaced it. A mention is not a dependency, and holds nothing up.

### SPD-1-13 A spec names the version it was checked against

A spec that is not retired MUST name the current version of every spec it depends on.

- **Applies to:** every spec that is not retired.
- **Reason:** when a spec changes, whatever uses its rules or terms is looked at again.
- **Proof:** each version named is the current one.
- **Review:** that the spec still means the same under that version.

```json
{
  "good": { "status": "draft", "named": ["2026.12.1"], "current": ["2026.12.1"] },
  "broken": { "status": "draft", "named": ["2026.12.1"], "current": ["2026.12.2"] }
}
```

A retired spec keeps the versions it had.

### SPD-1-14 A changed spec has a new version

A spec that changed MUST have a new version.

- **Applies to:** every spec that has an earlier copy.
- **Reason:** one version is always one text, so naming a version says exactly what was agreed.
- **Proof:** compared with an earlier copy, a change to the text under the front matter, the JSON file or `depends_on` comes with another version.
- **Review:** Nothing.

```json
{
  "good": { "changed": true, "before": "2026.12.1", "now": "2026.12.2" },
  "broken": { "changed": true, "before": "2026.12.1", "now": "2026.12.1" }
}
```

### SPD-1-15 A person approves a spec

An approved spec MUST have been approved by a person, unless its only change is the versions of the specs it depends on.

- **Applies to:** every approved spec.
- **Reason:** a tool can show that rules hold together, not that they are the right rules.
- **Proof:** `approved_by` says a person, or says a tool and an earlier approved copy differs only in those versions.
- **Review:** that the person named by `person` did approve this version.
- **Broken case:** `AToolNeverApprovesADraftOrANewText`

```json
{
  "good": { "status": "approved", "approvedBy": "tool", "onlyVersionsChanged": true },
  "broken": { "status": "approved", "approvedBy": "tool", "onlyVersionsChanged": false }
}
```

### SPD-1-16 An excuse gives its reason

An excuse MUST give its reason.

- **Applies to:** every excuse in a spec's JSON file.
- **Reason:** without one, nobody can tell when the excuse is no longer needed.
- **Proof:** the reason is not blank.
- **Review:** that the reason is good enough, and says when the excuse can go.

```json
{
  "good": { "reasons": ["The vendor's file has no version."] },
  "broken": { "reasons": [" "] }
}
```

### SPD-1-17 A rule can be retired

A rule MAY be retired, and a retired rule needs only its heading and its sentence.

- **Applies to:** every rule.
- **Reason:** a rule nobody wants stops judging anything, and its number stays taken.
- **Proof:** a retired rule conforms with no examples, and retiring any set of rules keeps SPD-1-8.
- **Review:** Nothing.

```json
{
  "good": { "retired": true, "good": 0, "broken": 0 },
  "broken": { "retired": false, "good": 0, "broken": 0 }
}
```

### SPD-1-18 A checker gives the verdicts of the table

A checker MUST give a rule the verdict that the table under "Levels and `excuse`" gives.

- **Applies to:** checkers, not specs.
- **Reason:** a MUST that fails quietly, or an excused one shown as met, hides what is wrong.
- **Proof:** the table, for every level, met or not, excused or not. The checker shipped here takes its verdicts from the model itself.
- **Review:** any other checker, and that each subject of a rule judged by subject gets a verdict of its own.
- **Broken case:** `AnExcuseIsNotConformance`

```json
{
  "good": { "level": "MUST", "met": false, "excused": true, "verdict": "excused" },
  "broken": { "level": "MUST", "met": false, "excused": true, "verdict": "met" }
}
```

### SPD-1-19 A person retires a spec

A retired spec MUST have been retired by a person.

- **Applies to:** every retired spec.
- **Reason:** retiring a spec turns all its rules off at once.
- **Proof:** `approved_by` says a person.
- **Review:** that the person did retire it.
- **Broken case:** `OnlyAPersonRetires`

```json
{
  "good": { "status": "retired", "approvedBy": "person" },
  "broken": { "status": "retired", "approvedBy": "tool" }
}
```

### SPD-1-20 A retired spec comes back as a draft

A retired spec that is brought back MUST be a draft first, with a new version.

- **Applies to:** every spec that was retired in an earlier copy.
- **Reason:** it was left alone while others changed, so it is read again before it is in force.
- **Proof:** compared with an earlier copy, it is a draft and its version is new.
- **Review:** Nothing.

```json
{
  "good": { "statusBefore": "retired", "before": "2026.12.1", "status": "draft", "now": "2026.12.2" },
  "broken": { "statusBefore": "retired", "before": "2026.12.1", "status": "approved", "now": "2026.12.2" }
}
```

Then a person approves it, as they would any draft. The draft has to reach the copy it is compared with before the approval does.

### SPD-1-21 Every spec follows the SPD specs

A spec MUST follow every SPD spec that is not retired, whatever its own prefix.

- **Applies to:** every spec.
- **Reason:** specs that share one form can be read, checked and combined in one way.
- **Proof:** every SPD spec shipped with the checker is one it checked this spec against.
- **Review:** Nothing.

```json
{
  "good": { "spdSpecs": ["SPD-1"], "heldTo": ["SPD-1"] },
  "broken": { "spdSpecs": ["SPD-1", "SPD-2"], "heldTo": ["SPD-1"] }
}
```

`spdSpecs` are the ones that ship with the checker, and `heldTo` the ones it checked this spec against. Each of their rules then gets its own verdict.

### SPD-1-22 Four rules cannot be excused

An excuse MUST NOT be given for SPD-1-15, SPD-1-19, SPD-1-21 or SPD-1-22.

- **Applies to:** every excuse in a spec's JSON file.
- **Reason:** they say who approves and retires a spec, that the SPD specs apply, and that these cannot be excused; an excuse for one would let a spec excuse itself from the rest.
- **Proof:** none of the four is excused, and an excuse for one has no effect, so the rule still blocks when it is not met.
- **Review:** Nothing.
- **Broken case:** `NoExcuseReachesTheseRules`

```json
{
  "good": { "excused": ["SPD-1-5", "ABC-1-1"] },
  "broken": { "excused": ["SPD-1-15"] }
}
```

### SPD-1-23 A rule has a name

A rule MUST have a name after its number.

- **Applies to:** every rule in use.
- **Reason:** a report or a reference that says `SPD-1-14` alone sends every reader to look it up.
- **Proof:** the heading goes on after the number.
- **Review:** that the name says what the rule says.

```json
{
  "good": { "name": "A spec has a version" },
  "broken": { "name": "" }
}
```

### SPD-1-24 A rule gives its reason

A rule MUST give the reason it is there.

- **Applies to:** every rule in use.
- **Reason:** whoever meets a case nobody thought of needs to know what the rule protects, and whether it still does.
- **Proof:** the Reason line is not blank.
- **Review:** that it says why, and does not repeat the rule.

```json
{
  "good": { "reason": "A refund is a record of its own." },
  "broken": { "reason": "" }
}
```

### SPD-1-25 A rule says what it applies to

A rule MUST say which cases it applies to.

- **Applies to:** every rule in use.
- **Reason:** a case the rule was never meant for is neither a failure nor an exception.
- **Proof:** the Applies to line is not blank.
- **Review:** that every kind of case is either in it or left out on purpose.

```json
{
  "good": { "appliesTo": "Every order, paid or not." },
  "broken": { "appliesTo": "" }
}
```

### SPD-1-26 A limit that will end is an excuse (retired)

A limit on what a rule applies to MUST NOT be one that is there only for now.

Only a person can judge it, so it is now part of the Guidance below.

### SPD-1-27 A rule is checked by proof

A rule MUST have a proof that decides whether it is met, and a person's review is never that proof.

- **Applies to:** every rule in use, in a spec that is not retired.
- **Reason:** a spec is there to give proofs, and a checker made from them. A rule that only a person can judge gives neither, and looks enforced when it is not.
- **Proof:** the line "Proof" or "Proof, by lemma" is not blank. In a draft, "Proof, not built yet" will do.
- **Review:** that the facts are read from the system itself, and none is somebody's judgement written down as a fact, such as `reviewed: true`.

```json
{
  "good": { "status": "approved", "proof": "Every total.", "planned": "" },
  "broken": { "status": "approved", "proof": "", "planned": "Every total." }
}
```

`planned` is the text of the line "Proof, not built yet", and `proof` the text of "Proof" and "Proof, by lemma" together. The generator sees that a Proof line has its predicate, and SPD-1-36 that a lemma named is there. This rule is judged by subject, each rule being one, so an excuse is for the rule it names and no other.

A person still approves the spec (SPD-1-15) and still checks what a proof leaves over (SPD-1-28). Neither stands in for a proof.

### SPD-1-28 A proof says what it leaves to a person

A rule that is checked by proof MUST also say what is left for a person to review.

- **Applies to:** every rule in use with a Proof line of any kind, built or not.
- **Reason:** a proof often settles only a part of a rule, and the rest is then taken as proved.
- **Proof:** a rule with any Proof line has a Review line that is not blank.
- **Review:** that the Proof line claims no more than the predicate decides, and the Review line names all the rest.

```json
{
  "good": { "proof": "Every total.", "planned": "", "review": "Nothing." },
  "broken": { "proof": "Every total.", "planned": "", "review": "" }
}
```

### SPD-1-29 A spec lists what it depends on

A spec MUST list in `depends_on` each spec whose rules its own rules cite.

- **Applies to:** a rule id in the sentence, the Applies to line or a Proof line of a rule in use, in a spec that is not retired. An id in a reason, a review, a note or an example is a mention.
- **Reason:** a dependency left out lets a change pass unseen.
- **Proof:** the spec of each rule cited there is among those in `depends_on`.
- **Review:** a term that is used with no rule id, and a spec that is listed and only mentioned: it holds this one up for nothing.
- **Broken case:** `ADependencyLeftOutIsFound`

```json
{
  "good": { "cited": ["ABC-2"], "dependsOn": ["ABC-2", "ABC-3"] },
  "broken": { "cited": ["ABC-2", "ABC-4"], "dependsOn": ["ABC-2", "ABC-3"] }
}
```

"An order total, as ABC-2-4 defines it, MUST be positive" cites ABC-2.

### SPD-1-30 Specs do not depend on each other in a circle

A spec MUST NOT depend on itself, directly or through other specs.

- **Applies to:** every spec that is not retired.
- **Reason:** in a circle no spec can be approved before the others, and a new version of one always leaves another behind.
- **Proof:** every circle, of any length, among the specs it reaches.
- **Review:** Nothing.
- **Broken case:** `ACircleNeverSettles`

```json
{
  "good": { "ids": ["ABC-1", "ABC-2", "ABC-3"], "dependsOn": [["ABC-2", "ABC-3"], ["ABC-3"], []] },
  "broken": { "ids": ["ABC-1", "ABC-2"], "dependsOn": [["ABC-2"], ["ABC-1"]] }
}
```

To break a circle, move the shared terms into a spec that both depend on, or make one of the two a mention.

### SPD-1-31 Every difference is settled

A difference found between a system and its spec MUST be settled: the system is fixed or has an issue open, the rule is excused, or the spec is corrected.

- **Applies to:** every difference, found by the checker or by a person.
- **Reason:** a difference that is known and left alone teaches people to pass over the next one.
- **Proof:** each entry under `bugs` is settled in one of the four ways, and one settled as `excused` has an excuse that counts.
- **Review:** that every difference a person found is written down, and is settled as it says.

```json
{
  "good": { "settled": "fixed", "excused": false },
  "broken": { "settled": "excused", "excused": false }
}
```

`excused` says whether the rule has an excuse that counts.

### SPD-1-32 An approved spec stays in force while it is changed

An approved spec MUST NOT go back to being a draft: a change to it stays off the main branch until it is approved.

- **Applies to:** every spec that is approved in an earlier copy.
- **Reason:** otherwise nothing is in force while the change is discussed, and everything that depends on the spec is held up.
- **Proof:** compared with the copy in force, the spec is still approved, or a person retired it.
- **Review:** that the draft is kept where nobody takes it for the approved text, such as a branch.
- **Broken case:** `AnApprovedSpecIsNeverADraftAgain`

```json
{
  "good": { "statusBefore": "approved", "status": "approved" },
  "broken": { "statusBefore": "approved", "status": "draft" }
}
```

The copy in force is the one on the main branch. A branch may hold the change as a draft; it cannot be merged until the change is approved. Git keeps the older texts.

### SPD-1-33 A folder of specs has an index

A folder of specs MUST have an index that a program can read easily, and that matches its specs and the sets of specs directly under them.

- **Applies to:** every folder that holds a spec.
- **Reason:** a person or a program sees which specs there are, which are in force and what depends on what, without opening each one, and gets from any spec to all those under it.
- **Proof:** the index is, entry for entry, the one generated from the specs. Every spec under another, at any depth, is reached from the index of the one directly above it. A new set of specs blocks until the index above lists it.
- **Review:** that the format is one the tools of the project read with no parser of their own, and that each title says briefly what its spec is about.

```json
{
  "good": { "index": ["ABC-1 draft"], "current": ["ABC-1 draft"] },
  "broken": { "index": ["ABC-1 draft"], "current": ["ABC-1 approved"] }
}
```

A spec is **under** another when its prefix is the other's with one or more further parts: `ABC-WEB-1` and `ABC-WEB-UI-1` are both under `ABC-1`. It is directly under it when no spec of the repo is between them. That can be anywhere in the git repo.

| Section | Holds |
|---------|-------|
| `specs` | Each spec of the folder: `id`, `title`, `file`, `status`, `version`, `dependsOn` and `neededBy` |
| `below` | Each set of specs directly under them: the `id` and `title` of the set's first spec, and `index`, the path from this folder to the index that lists the set. A set in several folders has an entry for each |

That index has a `below` of its own, so there can be any number of levels.

The format is the project's choice. The checker shipped here reads and writes JSON, `index.json`, unless the folder has a YAML one, `index.yaml`. Both hold the same.

The examples are shortened: a real entry has all its fields. `neededBy` lists the specs of the whole git repo. For an SPD spec, `neededBy` and `below` hold only those of its own folder, because that folder is copied from repo to repo.

### SPD-1-34 Outside pages are read and confirmed

Every outside page a spec links MUST be read in full, and what the spec says of it confirmed, before the spec is approved and again at each review or change.

- **Applies to:** every page at an `http` or `https` address in the text of a spec that is not retired. An address in a code block, or between backticks, is a value and not a link.
- **Reason:** a rule that rests on somebody else's page is wrong when the page never said it, or has changed since.
- **Proof:** every page linked is listed under `links` in the JSON file with a real day, not later than `updated_at`. Compared with an earlier copy, a change to the text or the JSON file needs each page read again: no such day is before the day the earlier copy was updated.
- **Review:** that each page was read from start to end on that day, and still says what the spec says of it; that each link's part of the page, after `#`, is there; and that the pages are read again when a spec is reviewed without a change.
- **Broken case:** `AnOldReadingDoesNotCoverAChange`

```json
{
  "good": {
    "status": "draft",
    "links": ["https://calver.org"],
    "listed": ["https://calver.org"],
    "readOn": ["2026-12-24"],
    "updatedAt": "2026-12-24T20:15:00Z",
    "changedSince": "2026-12-24T18:34:30Z"
  },
  "broken": {
    "status": "draft",
    "links": ["https://calver.org"],
    "listed": ["https://calver.org"],
    "readOn": ["2026-11-03"],
    "updatedAt": "2026-12-24T20:15:00Z",
    "changedSince": "2026-12-01T09:00:00Z"
  }
}
```

`links` are the pages in the text, each without its `#` part, and `listed` and `readOn` the pages and days in the JSON file. `changedSince` is when the earlier copy was updated, or empty when the text and the JSON file are the same or there is no earlier copy. A day is read as it is written, in the time zone of `updated_at`.

A person or an agent may do the reading. What could not be confirmed is said in the spec, or to the person asked to approve it. A page nobody can open is not confirmed: take the link out, or excuse the rule.

### SPD-1-35 A spec is edited in place

A change to a spec MUST be made in the spec's own file and the JSON file beside it, not in a copy.

- **Applies to:** every change to a spec, drafts included.
- **Reason:** a person can open the spec, watch the change as it is made, and take part in it. A copy hides the work until it is finished, and no check reads it. Once the two differ, a reader can't tell which one is the spec.
- **Proof:** no other Markdown file in the git repo, committed or not, has the spec's id in its front matter.
- **Review:** that the change was not drafted somewhere else first, such as in a work file or a chat.

```json
{
  "good": { "file": "ABC-1.md", "sameId": ["ABC-1.md"] },
  "broken": { "file": "ABC-1.md", "sameId": ["ABC-1.md", "../drafts/ABC-1-new.md"] }
}
```

`sameId` are the files with the spec's id, as paths from the spec's folder. A file that git ignores is not read, and outside a git repo the rule is reported as not checked.

### SPD-1-36 A lemma that proves a rule exists

A rule proved by lemma MUST name each lemma, and each is in the repo's models.

- **Applies to:** every rule in use with a "Proof, by lemma" line.
- **Reason:** a lemma that was renamed or removed proves nothing, and the rule would still look proved.
- **Proof:** the line names at least one lemma, and each is in a Dafny file of the git repo, committed or not, under the module named.
- **Review:** that the repo's gate proves each lemma, with no `assume` or axiom, and that together they say the whole rule. A comment can promise more than its lemma proves.

```json
{
  "good": {
    "named": ["Orders.AHeldOrderIsNeverLate"],
    "lemmas": ["Orders.AHeldOrderIsNeverLate", "Orders.APaidOrderShips"]
  },
  "broken": {
    "named": ["Orders.AHeldOrderIsNeverLate"],
    "lemmas": ["Orders.APaidOrderShips"]
  }
}
```

`lemmas` are those of the modules named. A file that git ignores is not read, and outside a git repo the rule is reported as not checked.

### SPD-1-37 A rule judged by subject misses none

A rule judged by subject MUST account for every subject, by its facts or by the reason why the rule is not about it.

- **Applies to:** the facts of every rule judged by subject.
- **Reason:** a subject that nobody gathered facts for would pass unseen.
- **Proof:** each subject listed has either facts or a reason, never both, and no other subject is named.
- **Review:** that the list of subjects comes from the system itself and not from the facts gathered, and that each reason is true for good. A subject left out only for now needs an excuse.
- **Broken case:** `AMissedSubjectIsFound`

```json
{
  "good": {
    "subjects": ["shop", "help", "lint"],
    "judged": ["shop", "help"],
    "leftOut": ["lint"]
  },
  "broken": {
    "subjects": ["shop", "help"],
    "judged": ["shop"],
    "leftOut": []
  }
}
```

The facts of a real system give all three. A rule none of whose cases names a subject is not judged by subject, and where the facts list subjects, the report names it.

## Guidance

No program can decide these, so they are advice and no rules.

- **A limit that will end is an excuse.** When Applies to leaves out a case that is only not fixed yet, nobody is reminded of it again. An excuse is shown until it is gone.

## What this spec does not cover

- Whether a rule's predicate means the same as its English. Examples test it at a few points; a person compares the two.
- Whether a rule is the right rule.
- How a real system's facts are read. That is each spec's own checker.
