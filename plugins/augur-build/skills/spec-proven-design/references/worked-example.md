# Worked example: a command and its skill

A real finding from the repo this skill comes from, then the loop that would have caught it. The files are in [../examples](../examples): `CMD-1.md`, `CMD-1.json`, `Cmd1.dfy`, `facts.json` and the index, `index.json`. The commands and descriptions in `facts.json` are made up; the fault is the real one.

## What happened

A plugin there ships commands with the same names as its skills. Each command had a short description of its own. Seen in Claude Code 2.1.332: the list Claude chooses from showed the command's description in place of the skill's, so the skill's trigger words were gone, and Claude stopped picking the skill for plain requests.

**A person found this by hand**, by noticing that the skills were not being used. No spec or tool found it. Nothing said the two descriptions had to match, so nothing could be wrong. That is the gap a spec fills.

## Spec

The fact the owner stated became a rule:

> A command's description MUST be its skill's description, word for word.

The good example is two equal texts. The broken one is a short description beside a full one. `CMD-1.json` adds a nearer miss, one capital letter apart, and records the bug under its rule.

The second rule, that a command's hint SHOULD list `help`, is a SHOULD: worth knowing, not worth stopping for.

The third began as "a skill's description says when to use the skill". No program can decide that, so it was no rule yet (SPD-1-27). It was made measurable: the description holds the words `Use when`. What cannot be measured, how to word the rest, went under Guidance.

## Proof

```dafny
predicate R1(command: string, skill: string) { command == skill }
```

Rule 2's predicate looks for a place in a text, and the prover does not search by itself. `R2Steps` in `Cmd1.dfy` shows it: name the place in the good example, and show that no place in the broken one will do.

## Run it

Copy `examples/` to a scratch folder, and from there, with this skill's folder as `$SKILL`:

```
node $SKILL/scripts/spec-proven.ts check CMD-1.md
node $SKILL/scripts/spec-proven.ts generate CMD-1.md --model Cmd1.dfy --examples Cmd1Examples.dfy --js cmd1.cjs
dafny verify --unicode-char:false --allow-deprecation --verify-included-files --resource-limit 200000000 Cmd1Examples.dfy
node $SKILL/scripts/spec-proven.ts facts CMD-1.md --js cmd1.cjs --facts facts.json
```

The last one stops:

```
CMD-1 2026.12.3: BLOCKED
  blocks: CMD-1-1 A command has its skill's description (MUST): A command's description MUST be its skill's description, word for word.
      commands/ship.md: {"command":"Runs a git action.","skill":"Ships the project's code. Use when asked to release."}
```

With `--verbose` it also shows that the same command's hint does not list `help`.

## Finding

Which is wrong, the command or the rule? The rule stands, since a shorter description did real harm. The command is wrong, so its description is fixed. Run `facts` again, and it says `ok`. `CMD-1.json` keeps the finding, settled as `fixed`.

Had the owner said that one command must differ, that would be an excuse, with the reason, under `CMD-1-1`. The report would still name it, as excused.
