---
id: CMD-1
version: 2026.12.3
updated_at: 2026-12-26T17:26:34Z
status: draft
approved_by:
depends_on:
---

# CMD-1: A command and its skill

A plugin can ship a command file with the same name as one of its skills. Claude reads the command's description when it decides what to load.

## Rules

### CMD-1-1 A command has its skill's description

A command's description MUST be its skill's description, word for word.

- **Applies to:** every command with the same name as a skill of its plugin.
- **Reason:** Claude sees the command's description in place of the skill's, so a shorter one hides when to use the skill.
- **Proof:** the two texts are equal, character for character.
- **Review:** Nothing.

```json
{
  "good": { "command": "Ships the project's code.", "skill": "Ships the project's code." },
  "broken": { "command": "Runs a git action.", "skill": "Ships the project's code." }
}
```

### CMD-1-2 A command's hint lists help

A command's argument hint SHOULD list `help`.

- **Applies to:** every command with an argument hint.
- **Reason:** a person sees that they can ask how the command works.
- **Proof:** the hint holds the text `help`.
- **Review:** that `help` is there as an argument, and not as part of another word.

```json
{
  "good": { "hint": "[status | help]" },
  "broken": { "hint": "[status]" }
}
```

### CMD-1-3 A description says when to use the skill

A skill's description MUST hold the words `Use when`.

- **Applies to:** every skill that Claude may choose by itself.
- **Reason:** the description is what Claude goes by when it chooses, and fixed words let a program see that the part is there.
- **Proof:** the description holds the text `Use when`.
- **Review:** that what follows names the requests the skill is for.

```json
{
  "good": { "skill": "Ships code. Use when asked to." },
  "broken": { "skill": "Ships code." }
}
```

## Guidance

A description that names requests in the words people use is chosen more often than one in the words of the code.

## What this spec does not cover

- Whether the description is a good one in other ways.
