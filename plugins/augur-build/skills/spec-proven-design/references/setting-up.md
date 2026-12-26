# Setting up a repo

`$SKILL` below is this skill's folder. Nothing is installed from it: the scripts run with Node alone.

## Before the first spec

1. **A prefix.** Capital letters and digits, a letter first: `ABC`. It stays with your rules for good, so the owner chooses it. SPD is this method's own. A set of specs within it adds a part, `ABC-WEB`: [many-specs.md](many-specs.md).
2. **Folders.** Any will do; `specs/` for the specs and `models/` for the Dafny files is the usual choice. Specs can also sit beside the code they are about, each folder with its own index: a spec is found by its id anywhere in the git repo.
3. **Node 22.18 or later**, to check. **[Dafny](https://dafny.org/latest/Installation) 4**, to generate and prove. In a language Dafny's JavaScript does not reach, call the verifier from the build.
4. **[augur-formal](https://www.npmjs.com/package/@simpleapps-com/augur-formal)**, when a rule needs what it already proves, or for its proof gate, which pins the prover's versions and reuses results. Its setup is in the `lemma-driven-design` skill. A first spec can do without it.

## The first spec

1. Write `specs/ABC-1.md` and `specs/ABC-1.json` ([writing-a-spec.md](writing-a-spec.md)). Start with two or three rules about something that exists and has gone wrong before.
2. Write the folder's index, and check the spec:

   ```
   node $SKILL/scripts/spec-proven.ts index specs
   node $SKILL/scripts/spec-proven.ts check specs/ABC-1.md
   ```

   Run `index` again after each change to a spec's title, status, version or dependencies. The index is `index.json`. For YAML, add `--format yaml` the first time: later runs keep to the file that is there. A formatter may lay out the JSON again, but tell it to leave `index.yaml` alone.

   `not checked: SPD-1-8, SPD-1-14, SPD-1-20, SPD-1-32` is normal here. They compare the spec with an earlier copy, once there is one in git: add `--since origin/main`.
3. Write `models/Abc1.dfy`, one predicate for each rule with a Proof line, and generate:

   ```
   node $SKILL/scripts/spec-proven.ts generate specs/ABC-1.md --model models/Abc1.dfy --examples models/Abc1Examples.dfy --js specs/abc1.cjs
   ```

4. Prove it. This verifies the model and the examples:

   ```
   dafny verify --unicode-char:false --allow-deprecation --verify-included-files --resource-limit 200000000 models/Abc1Examples.dfy
   ```

   `--unicode-char:false` makes a Dafny string count characters as JavaScript does ([Dafny's reference](https://dafny.org/latest/DafnyRef/DafnyRef)). A failure means an example, the predicate or the rule is wrong, or that the prover needs a step (`R<n>Steps`). Find out which; MUST NOT change an example to get past it.
5. Write the script that reads the real system and prints its facts:

   ```json
   { "ABC-1-1": [{ "where": "orders/17", "facts": { "cents": 0 } }] }
   ```

   `where` is shown when a rule fails. A rule about several things also names the `subject`: [many-specs.md](many-specs.md#rules-judged-by-subject). An empty list says there was nothing to check; leaving the rule out reports it as not checked.
6. Judge them:

   ```
   node $SKILL/scripts/spec-proven.ts facts specs/ABC-1.md --js specs/abc1.cjs --facts facts.json
   ```

7. Break one fact on purpose and see it fail.
8. Show the owner the rules, predicates and examples together. They approve the spec.

## Keeping it running

An installed skill's folder moves with each version ([where plugins are kept](https://code.claude.com/docs/en/plugins/loading.md#find-plugins-on-disk)), so a build must not point into it. Copy `scripts/` and `specs/` into the repo, side by side in one folder, and run them from there.

| When | Run |
|------|-----|
| Every push, and in CI | `check` on every spec, and `facts` on the system. They need only Node |
| When a spec or model changes, and before a merge | `generate --check`, the prover, and `check --since <main branch>` |
| When asked | `coverage` |

- Commit the generated files, and tell the formatter and linter to leave them alone. `generate --check` fails when one was edited, or when the model moved on without it.
- To name a rule in code, write its id in a comment: `// ABC-1-4`. `coverage` counts these.
- Keep `generate`'s Dafny version the same for everyone: another version may write different JavaScript.
