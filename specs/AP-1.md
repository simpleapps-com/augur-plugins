---
id: AP-1
version: 2026.12.5
updated_at: 2026-12-26T17:55:59Z
status: approved
approved_by: person
depends_on: SPD-1@2026.12.5
---

# AP-1: What an AP spec is

The AP specs hold this repo's rules for its marketplace, plugins and skills. This one says what an AP spec is.

**It is an extension of SPD-1.** [SPD-1](../plugins/augur-build/skills/spec-proven-design/specs/SPD-1.md) says what any spec is, and every rule of it applies here and is checked here. AP-1 holds only what this repo adds, so a rule of SPD-1 is never repeated in it. An AP spec is checked by both.

The key words, levels, statuses, the parts of a rule, the JSON file and `excuse` are SPD-1's.

An excuse for one of SPD-1's rules goes in the JSON file of the spec that needs it. An excuse for one of AP-1's rules goes in `AP-1.json`, and covers that rule for every AP spec.

## Rules

### AP-1-1 An AP spec has a CalVer version

An AP spec's version MUST be a CalVer, `YYYY.M.N`.

- **Applies to:** every spec in this repo's `specs/` folder.
- **Reason:** the plugins here use CalVer, and one scheme in one repo leaves nothing to look up.
- **Proof:** the form of the version.
- **Review:** Nothing.

```json
{
  "good": { "version": "2026.12.1" },
  "broken": { "version": "2026.01.1" }
}
```

SPD-1-4 makes this a SHOULD and leaves the choice of scheme to whoever owns the spec. This is that choice.

### AP-1-2 An AP spec has the prefix AP

An AP spec's id MUST start with `AP-`.

- **Applies to:** every spec in this repo's `specs/` folder. SPD-1 is the method's own, and is in its skill's folder.
- **Reason:** a rule's id says whose rule it is, wherever it is read.
- **Proof:** the first three characters of the id. SPD-1-2 decides the rest of its form.
- **Review:** Nothing.

```json
{
  "good": { "id": "AP-1" },
  "broken": { "id": "APX-1" }
}
```

### AP-1-3 A proved rule is given facts

A rule that is checked by proof MUST be given facts from this repo each time the specs are checked.

- **Applies to:** every rule in use with a Proof line, in every AP spec that is not retired.
- **Reason:** a proved rule that nothing is held to looks the same as one that is always followed.
- **Proof:** each such rule is among those the checker gathered facts for. An empty list of cases counts: it says there was nothing to check.
- **Review:** that the facts are the real ones, and that no case is left out of them.
- **Broken case:** `ARuleLeftOutIsFound`

```json
{
  "good": { "proved": ["AP-1-1", "AP-1-2"], "given": ["AP-1-1", "AP-1-2"] },
  "broken": { "proved": ["AP-1-1", "AP-1-2"], "given": ["AP-1-1"] }
}
```

### AP-1-4 An AP spec is checked by SPD-1 and AP-1

An AP spec MUST be checked against both SPD-1 and AP-1.

- **Applies to:** every spec in this repo's `specs/` folder, AP-1 included.
- **Reason:** AP-1 only adds to SPD-1, so either one alone checks a part of what an AP spec is.
- **Proof:** both are among the specs whose reports name this one.
- **Review:** Nothing.
- **Broken case:** `NeitherAloneIsEnough`

```json
{
  "good": { "heldTo": ["SPD-1", "AP-1"] },
  "broken": { "heldTo": ["SPD-1"] }
}
```

### AP-1-5 Generated files are current

A file generated from an AP spec or its model MUST be the one they generate now.

- **Applies to:** each AP spec's example lemmas and generated rules, once it has a rule checked by proof.
- **Reason:** the checker runs the generated rules, so an old copy goes on judging by a rule that has changed.
- **Proof:** the example lemmas are, by their SHA-256, the ones the spec gives now, and the generated rules name the SHA-256 of the current model.
- **Review:** the generated rules themselves, and a change in a file the model includes: only `pnpm proofs`, which generates them again with Dafny, sees either.

```json
{
  "good": { "recorded": "sha256 9f86d081", "current": "sha256 9f86d081" },
  "broken": { "recorded": "sha256 9f86d081", "current": "sha256 60303ae2" }
}
```

The examples are shortened: a real SHA-256 has 64 digits.

### AP-1-6 An outside fact is linked (retired)

A rule that rests on a fact from outside this repo MUST link the page that states it.

Only a person can judge it, so it is now part of the Guidance below.

### AP-1-7 A rule has one home

A rule of an AP spec MUST NOT be repeated word for word on another page of this repo or its wiki.

- **Applies to:** the wiki, `.claude/`, the root README, and comments in scripts. A plugin's own text is not one of these: it goes to people who do not have these specs.
- **Reason:** two copies drift apart, and nobody can say which one is the rule.
- **Proof:** no sentence there with a key word of RFC 2119 is, letter for letter, a rule in use.
- **Review:** a rule said again in other words. A page that needs the rule names it by its id. It may explain the rule and say how to follow it.
- **Broken case:** `ACopiedRuleIsFound`

```json
{
  "good": { "said": ["Every test MUST pass."], "rules": ["It MUST run."] },
  "broken": { "said": ["Every test MUST pass.", "It MUST run."], "rules": ["It MUST run."] }
}
```

### AP-1-8 A cited rule exists

A rule id that a page cites MUST be the id of a rule in use.

- **Applies to:** every id of an SPD or AP rule in the wiki, `.claude/`, the root README, the AP specs, and the scripts in `scripts/`. An id in a page's code block is an example, and a test may name a rule that does not exist.
- **Reason:** a page gives a rule's id in place of the rule (AP-1-7), so an id that leads nowhere leaves the reader with no rule at all.
- **Proof:** each id cited is among the rules in use, in SPD-1 and in every AP spec that is not retired.
- **Review:** that the rule cited is the one the page means, and says what the page says of it.
- **Broken case:** `AnIdOfNoRuleIsFound`

```json
{
  "good": { "cited": ["AP-2-4"], "inUse": ["AP-2-4", "AP-2-5"] },
  "broken": { "cited": ["AP-2-4", "AP-2-40"], "inUse": ["AP-2-4", "AP-2-5"] }
}
```

The wiki is a repo of its own. Where it is not beside this one, as in CI, the checker says that its pages were not checked.

## Guidance

No program can decide these, so they are advice and no rules.

- **An outside fact is linked.** A rule that rests on a fact from outside this repo, such as a vendor's limit, links the page that states it, in the rule or its notes. Such a fact changes without notice, and the link is where to look again. A fact that was only seen in use says that, with the version it was seen in.

## What this spec does not cover

- What SPD-1 already says.
- The rules for the marketplace, plugins and skills. Each has a spec of its own.
- How this repo's code is proved: see the wiki's Proofs page.
