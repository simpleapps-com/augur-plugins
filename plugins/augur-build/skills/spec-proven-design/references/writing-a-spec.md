# Writing a spec

The rules for a spec file are SPD-1's: [../specs/SPD-1.md](../specs/SPD-1.md). It is short; read it first. This page is how to write one well.

## Contents

- [The files](#the-files)
- [A rule](#a-rule)
- [When a rule cannot be proved](#when-a-rule-cannot-be-proved)
- [The predicate](#the-predicate)
- [Front matter](#front-matter)
- [An excuse](#an-excuse)

## The files

| File | Holds |
|------|-------|
| `index.json` or `index.yaml` | The index of the folder's specs, written by `index` |
| `ABC-1.md` | The rules, each with a good and a broken example |
| `ABC-1.json` | More examples, bugs and excuses, by rule, and the day each outside page was read |
| `Abc1.dfy` | The model: one predicate for each rule |
| `Abc1Examples.dfy` | Generated: a lemma for each example |
| `abc1.cjs`, `bignumber.cjs` | Generated: the rules as JavaScript, and the one library they need ([bignumber.js](https://github.com/MikeMcl/bignumber.js), MIT, with its licence) |

A new spec's JSON file is `{ "examples": {}, "bugs": {}, "excuses": {} }`. SPD-1 gives what each section holds.

A spec that links outside pages also has `"links": { "https://example.com/page": "2026-12-24" }`: each page, without its `#` part, and the day it was last read in full. Read them all again before the spec is approved, and whenever it is reviewed or changed (SPD-1-34). An address that is only a value goes between backticks or in a code block, and is not counted.

## A rule

````markdown
### ABC-1-4 An order's total is not negative

An order's total MUST NOT be negative.

- **Applies to:** every order, paid or not. A refund is not an order.
- **Reason:** the payment provider reads a negative total as money to send out.
- **Proof:** the total, in cents, is 0 or more.
- **Review:** that the total read is the one the customer is charged.

```json
{
  "good": { "cents": 0 },
  "broken": { "cents": -1 }
}
```

Notes go here. They are not part of the rule.
````

- One sentence, with exactly one key word in capitals. Two key words are two rules.
- Say what must be true, not how to do it.
- **Name:** a few words, so that a report can be read without the spec open. The number is what never changes; the name may.
- **Applies to:** the kinds of case the rule is about, and any that look alike and are not. "All but the old ones, for now" is not a limit but an excuse.
- **Reason:** what goes wrong without the rule. It settles the case nobody thought of. It comes from a source or from the owner, never from the writer alone. It MUST persuade a reader who has never met the owner: say what breaks, never who decided or when. That record goes in the commit or the issue, in plain words, not as a quote from a chat.
- **Proof:** how far the predicate goes, no further. **Review:** what is left for a person, or `Nothing.` Review is what a proof leaves over, never the only check.
- **Proof, by lemma:** for a rule about code that is already proved, name the lemmas in place of writing a predicate: `` - **Proof, by lemma:** `Orders.AHeldOrderIsNeverLate`, for every age. `` Read what each lemma's `ensures` says, not its comment or its name: it can prove one case of a rule that covers all. The rule needs no facts, and reports say "proved at the gate".
- Every rule has a proof: see [When a rule cannot be proved](#when-a-rule-cannot-be-proved). In a draft, a proof still to be written goes under **Proof, not built yet:**, and every report says so.
- **Broken case:** optional, the name of a lemma in the model that shows what goes wrong when the rule is broken.
- Take the examples from real cases, as near to the edge as they come: `0` and `-1` say more than `500` and `-500`. When a bug is found, add it to `examples` as a broken example, and to `bugs` as `{ "found": "...", "settled": "fixed" }`. The other ways to settle one are `issue <link>`, `excused` and `spec corrected`.
- Number rules from 1. Never reuse a number: mark an unwanted rule `### ABC-1-4 An order's total is not negative (retired)` and leave it in place.
- Say what the spec does not cover, under its own heading.

## When a rule cannot be proved

A rule that only a person can judge blocks (SPD-1-27). MUST settle it in this order, before asking anyone to approve the spec:

1. **Make it measurable.** Ask what a program would see when the rule is broken, and write the rule about that. "The README is clear" is no rule. "The README has the headings Install, Use and Privacy" is one. The proof MUST decide something that matters: a rule cut down until it always passes checks nothing.
2. **Move it to guidance.** What helps a person and cannot be measured goes under `## Guidance`, after the rules, with no number and no key word.
3. **Ask the owner for an excuse,** when it has to stay a rule. An excuse is for that rule alone: `"SPD-1-27": { "ABC-1-4": "<why, and when it can go>" }`. MUST NOT write it without their yes.

MUST NOT turn a judgement into a fact to get past this. `{ "reviewed": true }` or `{ "isClear": true }`, filled in by a person or an agent, proves only that somebody typed it. Each fact MUST be read from the system by a script.

## The predicate

```dafny
module ABC1 {
  // ABC-1-4
  predicate R4(cents: int) { cents >= 0 }
}
```

- `R<number>`, written on one line up to its `)`. Its parameters are the keys of the examples.
- Parameter types: `string`, `int`, `nat`, `bool`, and `seq<...>` of these.
- Pass facts, not verdicts. `R4(cents)` can be checked; `R4(isValid)` moves the decision into the script that nobody proves.
- No `requires`: the rule must answer for any facts a real system can hold.
- Dates, versions, front matter, RFC 2119 key words and more are already proved in [augur-formal](https://www.npmjs.com/package/@simpleapps-com/augur-formal). Use its definitions rather than your own.
- Two more names have a meaning to the generator:
  - `lemma R4Steps()`: when the prover cannot see that an example is right, prove it here. Every lemma for rule 4's examples calls it.
  - `lemma R4EveryChoice()`: required when rule 4 is a MAY. State that each choice the rule leaves open still conforms.

`generate` refuses a rule whose Proof line has no predicate, a predicate whose rule has no Proof line, a MAY without its lemma, and a broken case that is no lemma of the model.

Go further than the examples where it matters: state as lemmas that two rules never conflict, or that a rule covers every case. An example shows one point; a lemma shows them all.

## Front matter

```yaml
---
id: ABC-1
version: 2026.12.1
updated_at: 2026-12-24T17:00:00Z
status: draft
approved_by:
depends_on: ABC-2@2026.11.3
---
```

- Every spec MUST have a `version`. The scheme is the user's choice: use [CalVer](https://calver.org), `YYYY.M.N`, unless they choose another, such as [SemVer](https://semver.org/spec/v2.0.0.html).
- `depends_on` names each spec whose rules or terms this one uses, and the version it was checked against. Ask: would a change there change what this spec means? If not, it is a mention: name it in the text, and leave it out here.
- A spec named here is found in the same folder, or else anywhere in the same git repo; SPD-1 is found in this skill. SPD-1 applies to every spec, so it is listed only when a rule uses its terms.
- A draft may depend on drafts. An approved spec depends only on approved ones, and no spec depends on itself through others.
- `status` is `draft`, `approved` or `retired`. Retire a spec that is no longer wanted; never delete it or reuse its id.

## An excuse

```json
{ "excuses": { "ABC-1-4": "Orders before 2020 hold refunds as negative totals; they are read-only." } }
```

The key may be one of the spec's own rules, for `facts`, or one of SPD-1's, for `check`, except the four that SPD-1-22 names. Write what is different here and when the excuse can go. "Too much work" is debt, not a reason: ask the owner. One excuse covers its whole rule, so every other failure of that rule passes too. For a rule judged by subject, excuse only the subject that needs it: `"ABC-1-4": { "<subject>": "..." }`. When a kind of case differs for good, say so in Applies to instead.
