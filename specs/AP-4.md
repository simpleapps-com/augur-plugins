---
id: AP-4
version: 2026.12.5
updated_at: 2026-12-26T18:02:30Z
status: approved
approved_by: person
depends_on: AP-3@2026.12.3
---

# AP-4: A skill and its command

A skill is one folder in a plugin's `skills/`: its `SKILL.md`, which Claude reads when a request matches the skill's description, and the files that `SKILL.md` points to. A **command** is one Markdown file in a plugin's `commands/`, which lets a user type a skill's name and see what can follow it. This spec says what both hold.

The **frontmatter** is the block between two `---` lines at the top of either file, and the **body** is what follows it. A **reference file** is a Markdown file in a skill's `references` folder. A **shared block** is text that several skills hold word for word, between the marks `<!-- shared:<name> -->` and `<!-- /shared:<name> -->`. The pages that a rule links were read on 2026-12-26.

## Rules

### AP-4-1 A skill has only the fields every surface takes

A skill's frontmatter MUST have `name` and `description`, and beyond those only `license`, `compatibility`, `metadata` or `allowed-tools`.

- **Applies to:** the `SKILL.md` in every folder in a plugin's `skills/`. A folder without one, or one that does not start with `---`, has no fields.
- **Reason:** an upload of a skill to claude.ai fails on any other field, while Claude Code takes it, so the fault would be seen only after a release. The page says it of a skill that is uploaded; that it holds for one in a plugin is our reading.
- **Proof:** the two fields are there, and every field is one of the six.
- **Review:** Nothing.
- **Broken case:** `ARefusedFieldIsFound`

```json
{
  "good": { "fields": ["name", "description", "license"] },
  "broken": { "fields": ["name", "description", "argument-hint"] }
}
```

The six, and the error: [using skill frontmatter outside Claude Code](https://code.claude.com/docs/en/skills.md#using-skill-frontmatter-outside-claude-code). Which two are required: [skill structure](https://platform.claude.com/docs/en/agents-and-tools/agent-skills/overview#skill-structure).

### AP-4-2 A skill has its folder's name

The `name` in a skill's frontmatter MUST be the name of its folder.

- **Applies to:** every skill.
- **Reason:** the Agent Skills specification asks for it, and in Claude Code the name a user types comes from this field, so another name would hide the folder it runs.
- **Proof:** the two names, letter for letter.
- **Review:** Nothing.

```json
{
  "good": { "name": "launcher", "folder": "launcher" },
  "broken": { "name": "launch", "folder": "launcher" }
}
```

The rule: [name field](https://agentskills.io/specification#name-field). What a user types: [how a skill gets its command name](https://code.claude.com/docs/en/skills.md#how-a-skill-gets-its-command-name).

### AP-4-3 A skill's name is short and plain

A skill's name MUST be 1 to 64 small letters, digits and hyphens, with no hyphen at either end and no two together.

- **Applies to:** the `name` in every skill's frontmatter.
- **Reason:** the Agent Skills specification allows no other name.
- **Proof:** the length and the characters. A letter is `a` to `z`.
- **Review:** that the name says what the skill does, and is not vague, as `helper` or `tools` would be.

```json
{
  "good": { "name": "code-docs" },
  "broken": { "name": "code--docs" }
}
```

The form: [name field](https://agentskills.io/specification#name-field). What makes a good name: [naming conventions](https://platform.claude.com/docs/en/agents-and-tools/agent-skills/best-practices#naming-conventions).

### AP-4-4 A skill's name leaves out Anthropic and Claude

A skill's name MUST NOT hold `anthropic` or `claude`.

- **Applies to:** the `name` in every skill's frontmatter.
- **Reason:** Anthropic reserves both words and allows neither in a skill's name.
- **Proof:** neither word is anywhere in the name.
- **Review:** Nothing.
- **Broken case:** `AReservedWordIsFound`

```json
{
  "good": { "name": "code-docs" },
  "broken": { "name": "claude-tools" }
}
```

[Skill structure](https://platform.claude.com/docs/en/agents-and-tools/agent-skills/overview#skill-structure) gives the reserved words.

### AP-4-5 A description fits

A skill's description MUST be 1 to 1,024 characters long.

- **Applies to:** the `description` in every skill's frontmatter, written on one line, without the spaces around it.
- **Reason:** the Agent Skills specification allows no more, and Claude sees only the name and the description when it chooses a skill.
- **Proof:** the number of characters.
- **Review:** that it says what the skill does and when to use it, in the third person, with the words a user would type and the main use first.

```json
{
  "good": { "characters": 1024 },
  "broken": { "characters": 1025 }
}
```

The limit: [description field](https://agentskills.io/specification#description-field). How to write one: [writing effective descriptions](https://platform.claude.com/docs/en/agents-and-tools/agent-skills/best-practices#writing-effective-descriptions), and the main use first: [frontmatter reference](https://code.claude.com/docs/en/skills.md#frontmatter-reference).

### AP-4-6 A description has no angle brackets

A skill's description MUST NOT hold `<` or `>`.

- **Applies to:** the `description` in every skill's frontmatter. A placeholder is written `[name]`.
- **Reason:** Anthropic allows no XML tags in a description, and `<name>` reads as one. Claude Code also shows the two marks as `&lt;` and `&gt;`.
- **Proof:** neither character is there.
- **Review:** Nothing.

```json
{
  "good": { "description": "Reads clones/[name]." },
  "broken": { "description": "Reads clones/<name>." }
}
```

No tags: [skill structure](https://platform.claude.com/docs/en/agents-and-tools/agent-skills/overview#skill-structure). Square brackets instead: [angle brackets in a skill description](https://code.claude.com/docs/en/skills.md#angle-brackets-in-a-skill-description). Refusing a lone `<` or `>` too is ours: one rule for both.

### AP-4-7 A skill's body is small

A skill's body MUST be under 500 lines and about 5,000 tokens.

- **Applies to:** the body of every `SKILL.md`.
- **Reason:** the whole body is loaded each time the skill is used and stays for the rest of the conversation. When Claude Code shortens a long conversation it keeps only the first 5,000 tokens of a skill, so whatever came after them is lost.
- **Proof:** the number of lines, and the characters times 1.3, divided by 3.5, as the number of tokens.
- **Review:** that what is needed only sometimes is in a reference file, and that the most important instructions come first.

```json
{
  "good": { "lines": 126, "characters": 11000 },
  "broken": { "lines": 140, "characters": 16000 }
}
```

Both limits are Anthropic's advice ([token budgets](https://platform.claude.com/docs/en/agents-and-tools/agent-skills/best-practices#token-budgets), [how skills work](https://platform.claude.com/docs/en/agents-and-tools/agent-skills/overview#how-skills-work)); making them a MUST is ours. What is kept: [skill content lifecycle](https://code.claude.com/docs/en/skills.md#skill-content-lifecycle). The estimate is the [glossary's](https://platform.claude.com/docs/en/about-claude/glossary#tokens): about 3.5 characters to a token on older models, and about 30 percent more tokens on newer ones. It is about English text and is not a count.

### AP-4-8 SKILL.md names every reference file

A `SKILL.md` MUST name each of the skill's reference files by its path.

- **Applies to:** every Markdown file in the skill's `references` folder, however deep.
- **Reason:** Claude opens only the files it is told of, and may read only part of one that it finds through another reference file.
- **Proof:** the path of each is somewhere in `SKILL.md`, as `references/audit.md`.
- **Review:** that it says when to open each file.

```json
{
  "good": { "references": ["references/audit.md"], "named": ["references/audit.md"] },
  "broken": {
    "references": ["references/audit.md", "references/write.md"],
    "named": ["references/audit.md"]
  }
}
```

Why one level: [avoid deeply nested references](https://platform.claude.com/docs/en/agents-and-tools/agent-skills/best-practices#avoid-deeply-nested-references). Naming a file where it is needed: [add resources](https://claude.com/docs/skills/how-to.md#add-resources).

### AP-4-9 Every file SKILL.md links is there

A file that a `SKILL.md` links MUST be in the skill's folder.

- **Applies to:** every Markdown link to a file. A web address, and a link to a heading in `SKILL.md` itself, are not links to a file.
- **Reason:** Claude can't open a file that is not there, and in chat what it is given is a copy of the skill's own folder.
- **Proof:** each path linked, without its `#` part, is the path of a file in the folder.
- **Review:** a path that is named and not linked.
- **Broken case:** `ABrokenLinkIsFound`

```json
{
  "good": { "linked": ["references/audit.md"], "files": ["SKILL.md", "references/audit.md"] },
  "broken": { "linked": ["references/audits.md"], "files": ["SKILL.md", "references/audit.md"] }
}
```

Anthropic asks to check that every referenced file exists ([before uploading](https://claude.com/docs/skills/how-to.md#before-uploading)). What chat is given: [add scripts](https://claude.com/docs/skills/how-to.md#add-scripts).

### AP-4-10 A long reference file starts with its contents

A reference file of more than 100 lines MUST have `Contents` as its first `##` heading.

- **Applies to:** every reference file. Headings inside a code block do not count.
- **Reason:** Claude may read only the start of a long file, and the list shows it what else is there.
- **Proof:** the number of lines, and the first `##` heading.
- **Review:** that the list names every section.

```json
{
  "good": { "lines": 174, "headings": ["Contents", "The folders"] },
  "broken": { "lines": 101, "headings": ["The files", "A rule"] }
}
```

[Structure longer reference files with a table of contents](https://platform.claude.com/docs/en/agents-and-tools/agent-skills/best-practices#structure-longer-reference-files-with-a-table-of-contents). The heading's name is ours.

### AP-4-11 SKILL.md names a connector, not a tool's long name

A `SKILL.md` MUST NOT hold a tool name that starts with `mcp__`.

- **Applies to:** every `SKILL.md`. A reference file may hold one where the long name is the subject, as in a permission rule.
- **Reason:** the long name holds how the connector was added, so the same tool has another name on another surface.
- **Proof:** no word starts with `mcp__`.
- **Review:** that the connector is called by the name it is listed under (AP-3-17), and the tool by its own name or what it does.

```json
{
  "good": { "words": [] },
  "broken": { "words": ["mcp__claude_ai_Example__list"] }
}
```

`words` are the words that hold two underscores together. Seen in use with Claude Code 2.1.358: one connector's tools start with `mcp__claude_ai_` when it was added on claude.ai, and with `mcp__plugin_` when a plugin brought it to Claude Code. Anthropic asks for the server's name before the tool's ([MCP tool references](https://platform.claude.com/docs/en/agents-and-tools/agent-skills/best-practices#mcp-tool-references)).

### AP-4-12 Every skill answers help

A `SKILL.md` MUST have the shared block `help`.

- **Applies to:** every skill.
- **Reason:** a user who types `help` after any skill's name gets a short answer that changes nothing.
- **Proof:** a shared block of that name is there. AP-4-13 holds its text to the others'.
- **Review:** the answer a skill gives, in a new session.

```json
{
  "good": { "blocks": ["help"] },
  "broken": { "blocks": ["git-safeguard"] }
}
```

### AP-4-13 Every copy of a shared block is the same

The copies of a shared block MUST be the same text.

- **Applies to:** every block in a `SKILL.md` or a reference file, in all plugins.
- **Reason:** a skill is loaded without the others, so each carries its own copy of a safeguard, and a change made to one copy only would leave the others behind.
- **Proof:** a fingerprint (SHA-256) of each copy, against the first.
- **Review:** Nothing.
- **Broken case:** `ACopyThatDiffersIsFound`

```json
{
  "good": { "copies": ["a1", "a1"] },
  "broken": { "copies": ["a1", "a1", "b2"] }
}
```

### AP-4-14 Every shared block is closed

Each mark of a shared block MUST be the start or the end of a whole block.

- **Applies to:** every `SKILL.md` and reference file.
- **Reason:** a block whose end is missing or misspelled is not found, so AP-4-13 would not compare it.
- **Proof:** there are twice as many marks as blocks.
- **Review:** Nothing.

```json
{
  "good": { "marks": 4, "blocks": 2 },
  "broken": { "marks": 3, "blocks": 1 }
}
```

### AP-4-15 A command is named after a skill

A command's file name MUST be the name of a skill in the same plugin.

- **Applies to:** every Markdown file in a plugin's `commands` folder. The name is without `.md`.
- **Reason:** a command only adds what a user sees while typing, and the skill does the work, so a command with no skill has nothing behind it.
- **Proof:** the name is among the plugin's skills.
- **Review:** that a skill with subcommands has a command.

```json
{
  "good": { "command": "launcher", "skills": ["launcher", "repo"] },
  "broken": { "command": "launch", "skills": ["launcher", "repo"] }
}
```

A skill can't carry the hint itself: `argument-hint` is not one of AP-4-1's six fields.

### AP-4-16 A command has its skill's description

A command's description MUST be its skill's description, word for word.

- **Applies to:** every command. One whose skill is missing is compared with no text.
- **Reason:** in Claude Code the command takes its skill's place in the list Claude chooses from, so a shorter text loses the words that would have led Claude to the skill.
- **Proof:** the two texts, letter for letter.
- **Review:** Nothing.

```json
{
  "good": { "command": "Installs cld.", "skill": "Installs cld." },
  "broken": { "command": "Run the launcher.", "skill": "Installs cld." }
}
```

Seen in use with Claude Code 2.1.332: the list showed the commands' short descriptions in place of the skills', and Claude stopped choosing the skills for plain requests.

### AP-4-17 A command's hint lists help

A command's `argument-hint` MUST list `help` last in its brackets.

- **Applies to:** every command.
- **Reason:** the hint is where a user sees what can follow the name, and every skill answers `help` (AP-4-12).
- **Proof:** the hint holds ` | help]` or `[help]`.
- **Review:** that the hint lists every subcommand, in the skill's order.

```json
{
  "good": { "hint": "[write | audit | help]" },
  "broken": { "hint": "[write | audit]" }
}
```

### AP-4-18 A command hands over to its skill

A command's body MUST name its own skill, no other, and pass on `$ARGUMENTS`.

- **Applies to:** every command.
- **Reason:** the command puts what a user typed where the skill reads it, and does not leave that to what Claude Code adds by itself. Steps written in two places drift apart.
- **Proof:** the skills the body names, written as the name in backticks before the word `skill` or loaded with `Skill("...")`, are this one only; and `$ARGUMENTS` is in the body.
- **Review:** that the body holds no steps or safeguards of its own, and says what happens when nothing is typed after the name.
- **Broken case:** `AnotherSkillIsFound`

```json
{
  "good": { "command": "launcher", "named": ["launcher"], "placeholders": ["$ARGUMENTS"] },
  "broken": { "command": "launcher", "named": ["launcher"], "placeholders": [] }
}
```

[Pass arguments to skills](https://code.claude.com/docs/en/skills.md#pass-arguments-to-skills) says what `$ARGUMENTS` is.

### AP-4-19 A skill asks before it changes live data

A skill that can change live data MUST have the shared block `live-data`.

- **Applies to:** every skill of a plugin that has a connector. Live data is what a connector can change: a site's data, a client's records or an account. `specs/live-data-skills.json` says of each such skill whether it can.
- **Reason:** such a change is seen at once by the people who use the data, and some can't be undone. The block has Claude show the exact change and wait for a yes.
- **Proof:** the list says `no` for the skill, or the block is there. A skill that is not on the list is `unlisted`, so a new one is not passed over. AP-4-13 holds the block's text to the others'.
- **Review:** that each `no` is right, that nothing else in the skill says otherwise, and that it does not ask twice.
- **Broken case:** `ASkillLeftOffTheListIsFound`

```json
{
  "good": { "changes": "yes", "blocks": ["help", "live-data"] },
  "broken": { "changes": "yes", "blocks": ["help"] }
}
```

### AP-4-20 A skill says what it does on each surface

A skill MUST have a section `Where it runs`.

- **Applies to:** every skill.
- **Reason:** the same skill is installed in chat, where its folder is copied into a sandbox, so a step that needs the user's own computer would fail there without a word. One name for the section lets a program see that it is there.
- **Proof:** a `##` heading of `SKILL.md` is `Where it runs`.
- **Review:** that the section says what the skill does where there is no shell, local file or browser, and that the skill is of use in chat or says plainly that it is not.

```json
{
  "good": { "headings": ["Where it runs", "Steps"] },
  "broken": { "headings": ["Steps", "Help"] }
}
```

What chat is given: [add scripts](https://claude.com/docs/skills/how-to.md#add-scripts). Commands that a skill runs as it loads do not work in chat on claude.ai ([using skill frontmatter outside Claude Code](https://code.claude.com/docs/en/skills.md#using-skill-frontmatter-outside-claude-code)).

### AP-4-21 A skill's outside facts have a source (retired)

A fact in a skill that comes from outside this repo MUST link the page that states it, or say who saw or measured it.

Only a person can judge it, so it is now part of the Guidance below.

## Guidance

No program can decide these, so they are advice and no rules.

- **A write that is not to live data.** A subcommand the user typed is the yes for the writes its skill lists under it, and for no others; to ask again for those only slows them down. A post in the project tool that the team shares with its clients always takes a draft and then a yes.
- **An outside fact has a source.** A vendor's behaviour, a limit, a standard or any advice links the page that states it, worded no stronger than the page, or says who saw or measured it. A reader can then check it, and a later reader can see that it changed.

## What this spec does not cover

- Whether a skill makes Claude's answers better. That is tested, not read: see the wiki's Skill-Authoring page.
- A mod's commands, which are in its code.
- The scripts a skill runs: see the wiki's Proofs page.
- Private words, which `scripts/check-banned-strings.sh` looks for.
- What `claude plugin validate` already refuses, such as frontmatter that can't be read as YAML. This repo runs it too.
