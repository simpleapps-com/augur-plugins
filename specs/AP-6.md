---
id: AP-6
version: 2026.12.3
updated_at: 2026-12-26T18:02:30Z
status: approved
approved_by: person
depends_on:
---

# AP-6: The agent's instructions

The **instructions** are what Claude Code loads by itself for an agent that works on this repo: `CLAUDE.md` and the **rules**, which are the Markdown files in `.claude/rules/` and its folders. This spec says what they hold and how they stay short, true and in agreement.

They are guidance: an agent reads them and tries to follow them, and nothing enforces them ([how Claude remembers your project](https://code.claude.com/docs/en/memory.md#claude-md-vs-auto-memory)). What has to hold every time is in a spec with a check, or in a hook.

The conventions come from the [`rules` skill](https://github.com/simpleapps-com/augur-plugins/blob/main/plugins/augur-build/skills/rules/SKILL.md), for any project. This spec holds this project's instructions to them. The pages that a rule links were read on 2026-12-26.

A **core** is a rule's text that the `rules` skill gives to every project, between two marks, such as `<!-- core:git-safety -->`. A project adds its own lines after it.

## Rules

### AP-6-1 CLAUDE.md is short

A `CLAUDE.md` MUST be under 200 lines.

- **Applies to:** `CLAUDE.md` and `.claude/CLAUDE.md`.
- **Reason:** it is loaded in every session, and a longer file takes more context and is followed less well.
- **Proof:** the number of lines is below 200.
- **Review:** what each line is for. An `@path` import adds its lines to the cost, and is not counted here.

```json
{ "good": { "lines": 199 }, "broken": { "lines": 200 } }
```

The number is Anthropic's [target](https://code.claude.com/docs/en/memory.md#write-effective-instructions). It is a MUST here by this project's choice.

### AP-6-2 CLAUDE.md links the wiki's two lists

`CLAUDE.md` MUST link the wiki's `Home` and its sidebar.

- **Applies to:** `CLAUDE.md`, also where the wiki is not beside this repo.
- **Reason:** both list every page (AP-5-2), so an agent reaches each page from them. A list in `CLAUDE.md` too would be a third copy to keep in step.
- **Proof:** `Home` and `_Sidebar` are among the pages that `CLAUDE.md` links.
- **Review:** that `CLAUDE.md` tells the agent to read `Home` and open the page for its work, and holds no list of the pages.

```json
{
  "good": { "linked": ["Home", "_Sidebar"] },
  "broken": { "linked": ["Home"] }
}
```

### AP-6-3 A link in the instructions leads somewhere

A link in the instructions to a page, a heading or a file of ours MUST lead to one that exists.

- **Applies to:** every link by relative path in `CLAUDE.md` and the rules, outside code blocks and backticks. A link to the wiki is checked where the wiki is beside this repo.
- **Reason:** an instruction is a must and a pointer to its detail, so a dead pointer costs context and gives nothing.
- **Proof:** each link's target is among those that are there.
- **Review:** the skills that a rule names, which a script cannot see installed.
- **Broken case:** `ADeadPointerIsFound`

```json
{
  "good": { "linked": ["wiki/Proofs.md#rules"], "there": ["wiki/Proofs.md#rules"] },
  "broken": { "linked": ["wiki/Proofs.md#rule"], "there": [] }
}
```

### AP-6-4 A core is the skill's, word for word

A core in the rules MUST be the same as the `rules` skill's.

- **Applies to:** each core that the skill has, in the rule of the same name. `tldr-last` is optional, and is compared where the rule is there. In the `git-safety` core, `[git safeguard]` stands for the skill's shared block of that name.
- **Reason:** a core keeps the agent from harm, such as a git write that nobody asked for, and a small rewording can weaken it without anyone seeing.
- **Proof:** the two texts have the same fingerprint.
- **Review:** a wording that is better here goes to the skill, so that every project gets it.

```json
{
  "good": { "copy": "a1", "core": "a1" },
  "broken": { "copy": "b2", "core": "a1" }
}
```

### AP-6-5 The needed rules are there

The rules MUST have `bash-simplicity`, `git-safety`, `lessons`, `no-memory`, `subagent-briefing`, `verify-before-asserting` and `work-habits`.

- **Applies to:** the files of `.claude/rules/`, by name.
- **Reason:** these are the ones that the `rules` skill gives to every project that is worked on in Claude Code.
- **Proof:** the seven are among the names.
- **Review:** the skill's rules that depend on the project, such as `workflow`.

```json
{
  "good": {
    "rules": [
      "bash-simplicity",
      "git-safety",
      "lessons",
      "no-memory",
      "project",
      "subagent-briefing",
      "verify-before-asserting",
      "work-habits"
    ]
  },
  "broken": {
    "rules": [
      "bash-simplicity",
      "lessons",
      "no-memory",
      "subagent-briefing",
      "verify-before-asserting",
      "work-habits"
    ]
  }
}
```

### AP-6-6 A rule's only field is paths

A rule's front matter MUST NOT have a field other than `paths`.

- **Applies to:** every rule. Most have no front matter, and load in every session.
- **Reason:** `paths` is the only field that Claude Code reads there. It ignores any other without an error, so a misspelled `path` loads the rule in every session.
- **Proof:** every field is `paths`.
- **Review:** whether a rule about some files only has `paths`.
- **Broken case:** `AnotherFieldIsFound`

```json
{ "good": { "fields": ["paths"] }, "broken": { "fields": ["path"] } }
```

The field: [rule frontmatter reference](https://code.claude.com/docs/en/memory.md#rule-frontmatter-reference).

### AP-6-7 A pattern matches from either folder

A pattern in `paths` MUST start with `**/`.

- **Applies to:** every pattern of every rule that has `paths`.
- **Reason:** a pattern is relative to the folder that holds `.claude`. Here that is the project folder for a session that runs there, through a link to this repo's `.claude`, and this repo for one that runs here.
- **Proof:** each pattern starts with those three characters.
- **Review:** that each pattern still matches the files it is for.
- **Broken case:** `APatternFromOneFolderIsFound`

```json
{
  "good": { "patterns": ["**/models/**"] },
  "broken": { "patterns": ["models/**"] }
}
```

How patterns are read: [path-specific rules](https://code.claude.com/docs/en/memory.md#path-specific-rules). What was tested here: the wiki, Development, "Claude Code rules".

### AP-6-8 A rule is short

A rule SHOULD have at most 300 words.

- **Applies to:** every rule but `lessons` and those with a core. A core's length is the price of not rewording it, and a limit must never stop a lesson from being written.
- **Reason:** a rule with more words than that is a skill or a wiki page in the wrong place, and its words are paid for in every session.
- **Proof:** the number of words, without the front matter, is no more than 300.
- **Review:** the lessons, by `/rules lessons`, which moves the settled ones out.

```json
{ "good": { "words": 300 }, "broken": { "words": 301 } }
```

### AP-6-9 There is one set of instructions

Where there is an `AGENTS.md`, `CLAUDE.md` MUST import it.

- **Applies to:** `AGENTS.md` at the root of this repo or in `.claude/`. This repo has none.
- **Reason:** other tools read `AGENTS.md`. Claude Code by default reads only `CLAUDE.md` where both are there, so without the import two agents on the same repo follow different instructions.
- **Proof:** there is no `AGENTS.md`, or `CLAUDE.md` has an `@` import of it.
- **Review:** that a new `AGENTS.md` holds what every tool needs, and `CLAUDE.md` only what is Claude's.

```json
{
  "good": { "agents": false, "imported": false },
  "broken": { "agents": true, "imported": false }
}
```

When each file is read: [AGENTS.md](https://code.claude.com/docs/en/memory.md#agents-md).

### AP-6-10 An instruction is a must and a pointer (retired)

An instruction SHOULD say what to do and link to the detail, not hold it.

Only a person can judge it, so it is now part of the Guidance below.

### AP-6-11 The instructions agree (retired)

Two instructions MUST NOT contradict each other.

Only a person can judge it, so it is now part of the Guidance below.

### AP-6-12 The instructions hold no version and no path of one machine

The instructions MUST NOT hold a version number, or a path on one machine.

- **Applies to:** `CLAUDE.md` and the rules, outside code blocks. A version is a SemVer, and so is a CalVer in the form this repo uses, `YYYY.M.N` with no leading zeros. A path on one machine starts in a person's own folder, `/Users/` or `/home/`.
- **Reason:** they are read as true in every session, and nothing tells an agent that a number is out of date.
- **Proof:** no word is a version by [SemVer](https://semver.org/spec/v2.0.0.html), and none starts with either folder.
- **Review:** anything else that changes without them: a count, recent activity. The date of an owner's decision or of a lesson is a record and does not change.
- **Broken case:** `AVersionIsFound`

```json
{
  "good": { "words": ["2026-12-24", "plugins/repo", "2119"] },
  "broken": { "words": ["plugins/repo", "1.4.0"] }
}
```

`words` are those with a digit or a slash, without the marks around them.

### AP-6-13 The instructions hold no banned word

The instructions MUST NOT hold a string of the banned-strings list.

- **Applies to:** `CLAUDE.md` and the rules, where the machine has the list. It is each committer's own, outside the repo, and the checker says when there is none, as in CI.
- **Reason:** this repo is public, and so is its history.
- **Proof:** no line holds a listed string.
- **Review:** what is private and not on the list, above all in a new lesson: client names, site ids, credentials, internal host names and personal details.

```json
{
  "good": { "lines": [] },
  "broken": { "lines": [7] }
}
```

### AP-6-14 A lesson has a rule, a why and a date

A lesson MUST give its rule, its why and its date.

- **Applies to:** each bullet of `lessons.md`.
- **Reason:** the rule says what to do, and the why lets an agent decide a case that the rule does not name. The date shows which lessons are settled.
- **Proof:** it has a key word of RFC 2119 in capitals, `Why:` once, and a date in brackets.
- **Review:** that the why is the intention, that it came from the user or a source, and that the rule is general enough for the same mistake in another form.

```json
{
  "good": { "rules": 1, "whys": 1, "dates": 1 },
  "broken": { "rules": 1, "whys": 0, "dates": 1 }
}
```

The three numbers count the key words, the whys and the dates. The key words: [RFC 2119](https://www.rfc-editor.org/rfc/rfc2119).

### AP-6-15 A lesson tells no story (retired)

A lesson MUST NOT tell its incident or quote a person.

Only a person can judge it, so it is now part of the Guidance below.

### AP-6-16 A mistake is fixed at its cause (retired)

A lesson MUST NOT stand in for a fix.

Only a person can judge it, so it is now part of the Guidance below.

### AP-6-17 An instruction has no soft words

An instruction MUST NOT have a soft word in place of a key word of RFC 2119.

- **Applies to:** `CLAUDE.md` and the rules, outside code blocks and backticks. The soft words are `prefer`, `try to`, `ideally`, `consider`, `if possible`, `as needed` and `avoid`.
- **Reason:** soft wording leaves the agent to decide how binding an instruction is.
- **Proof:** none of the seven is among the line's words, or its pairs of words, in small letters.
- **Review:** an instruction with no key word and no soft word either, and that a fact is not dressed as a rule: where everything is a must, the real ones no longer stand out.
- **Broken case:** `ASoftWordIsFound`

```json
{
  "good": { "words": ["must", "verify"] },
  "broken": { "words": ["try", "to", "verify", "try to", "to verify"] }
}
```

## Guidance

No program can decide these, so they are advice and no rules.

- **An instruction is a must and a pointer.** It says what to do and links to the detail, which is on the wiki or in a skill and loads when it is needed. Ask of each new line whether an agent needs it in every session, and could not find it in the code by itself ([keep CLAUDE.md short](https://code.claude.com/docs/en/best-practices.md#keep-claude-md-short)). A rule in a spec is given by its id.
- **The instructions agree.** Where two contradict, Claude may follow either ([consistency](https://code.claude.com/docs/en/memory.md#write-effective-instructions)). Compare each new or changed one with the others, and with the specs.
- **A lesson tells no story.** It does not tell its incident or quote a person: an agent takes one example for the only case, and a chat message is not written to be published. The incident goes in the commit message, in plain words.
- **A mistake is fixed at its cause.** That is a wiki page, a skill, a rule, a spec, a test or a check. A lesson beside a wrong page leaves the page wrong. It is for a cause in the agent's own judgement, which none of those can hold.

## What this spec does not cover

- The skills and commands: AP-4. The wiki and the README: AP-5.
- `.claude/settings.json`, which holds permissions and not instructions.
- A person's own `~/.claude/CLAUDE.md`, and the instructions of other projects.
- What each rule says. The `rules` skill's cores and catalogue do.
