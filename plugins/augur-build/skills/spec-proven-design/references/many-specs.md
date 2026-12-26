# Specs within specs

How SPD-1's rules on ids, subjects and lemmas are used together. They say nothing about what is specified: what a prefix stands for, what the subjects are and where the files sit are for your own specs to say.

## Ids

| Id | Is |
|----|----|
| `ABC-1`, `ABC-1-4` | A spec, and its rule 4 |
| `ABC-AH-1`, `ABC-AH-1-4` | A spec of the set `AH` within `ABC`, and its rule 4 |

- A prefix can have any number of parts (SPD-1-2). The owner chooses each one.
- The prefix shows whose the spec is. What it uses goes in `depends_on`.
- Specs can sit in any folders of one git repo: each is found by its id, and each folder has its own index (SPD-1-33).

## The index of what is below

A folder's index, `index.json` or `index.yaml`, lists its own specs under `specs`. Under `below` it has one entry for each set of specs directly under them, wherever it is: the id and title of its first spec, and the path to the index file there. That index lists the set and the next level, down to any depth (SPD-1-33). So the first spec's index is where to start, and nobody keeps a list by hand.

```json
{
  "specs": [{ "id": "ABC-1", "title": "The whole system", "file": "ABC-1.md", "status": "approved", "version": "2026.12.1", "dependsOn": [], "neededBy": [] }],
  "below": [{ "id": "ABC-AH-1", "title": "Signing in", "index": "../auth/specs/index.json" }]
}
```

```
ABC-1 ─┬─ ABC-AH-1
       └─ ABC-WEB-1 ─── ABC-WEB-UI-1
```

- The title of a set's first spec is all that the index above says of the set, so it MUST say what the set is about.
- After adding a spec, run `index` on its folder. When it is the first of its set, or its set moves or has a new title, run it on the folder above too. `check` blocks the spec until both are current. Do the same for a spec that another starts or stops to depend on.
- An index is not part of a spec, so adding a spec below changes no version and needs no approval of the spec above.

## Rules judged by subject

When a rule is about several things, name each as a `subject` in the facts, and list all of them once:

```json
{
  "subjects": ["one", "two", "three"],
  "ABC-3-1": [
    { "subject": "one", "where": "its name", "facts": { "name": "first" } },
    { "subject": "two", "where": "its name", "facts": { "name": "second" } },
    { "subject": "three", "leftOut": "It has no name." }
  ]
}
```

- Each subject gets its own verdict.
- The spec's own Applies to line says what the subjects are. MUST read the list from the system itself, never from the cases gathered. A file the project already keeps is a good source, such as `pnpm-workspace.yaml` in a pnpm project: the script that gathers the facts reads it, and SPD-1 asks for no such file. A subject with neither facts nor a `leftOut` blocks (SPD-1-37).
- `leftOut` is for a subject the rule was never meant for. One that breaks the rule needs an excuse.
- An excuse for one subject goes in the JSON file of the spec that has the rule: `"excuses": { "ABC-3-1": { "two": "..." } }`.

## Between two specs

- MUST NOT repeat a rule of another spec: name its id. When a rule cites or rests on another spec's, that is a dependency, and `depends_on` pins its version (SPD-1-29).
- Where the code is already proved, name the lemma (**Proof, by lemma**, [writing-a-spec.md](writing-a-spec.md#a-rule)) and write no second model.
