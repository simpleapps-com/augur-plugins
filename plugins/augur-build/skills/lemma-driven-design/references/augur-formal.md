# augur-formal

[`@simpleapps-com/augur-formal`](https://www.npmjs.com/package/@simpleapps-com/augur-formal) is the proved Dafny library every model builds on, and the proof gate every project runs. Its README (`node_modules/@simpleapps-com/augur-formal/README.md`, once installed) is the reference for what it holds and how its commands behave; this file is how to use it in lemma-driven design. Where they disagree, the README of the installed version wins.

Key words MUST, SHOULD, MAY per [RFC 2119](https://www.rfc-editor.org/rfc/rfc2119).

## Contents

- [What it gives you](#what-it-gives-you)
- [augur-formal first](#augur-formal-first)
- [Set up](#set-up)
- [Loading the library](#loading-the-library)
- [The commands](#the-commands): the layers report, coverage's exceptions, the audit's marks
- [What the gate checks](#what-the-gate-checks)
- [When only the gate fails](#when-only-the-gate-fails)
- [Upgrading](#upgrading)
- [What goes upstream](#what-goes-upstream)

## What it gives you

- **Proved definitions and lemmas**, in four layers (the README, "Using it"): `foundation/` (general helpers: JavaScript string scans as `Utils`, the general `Scans`, `Lists`, `Digits`, `Durations`, character classes in `Foundation`), `standards/` (public standards: JSON, URIs, HTTP, OAuth 2.0 and its tokens, timestamps, UTF-8, robots.txt, WCAG, PHP 8.3's own functions and more), `patterns/` (State, CircuitBreaker, SingleFlight, RenewingSecret), and `utils/` (concrete rules on a standard or pattern: paging, path names, text forms). Every module is named `AugurFormal.<Name>`. The README's per-layer lists name every module and what it covers.
- **Commands** that check a project's own models: the proof gate (`augur-formal-verify`), LemmaScript's check with a cache (`augur-formal-lsc-check`), a layers report (`augur-formal-layers`), proof coverage (`augur-formal-coverage`), and the pinned Z3 (`augur-formal-z3`).

## augur-formal first

A model and a link MUST use the package's definition or lemma wherever one states the same thing, never a local copy, alias or bridge lemma, and the link proves the code against the package's definition.

1. **Search before writing any definition or lemma.** Read the README's module lists for the area, then search the sources for the name or the shape (`grep -rn "function IndexOfCode" node_modules/@simpleapps-com/augur-formal`). A JavaScript built-in the code calls (`slice`, `indexOf`, `trim`, `startsWith`) almost always has a `Utils` definition already.
2. **Use it directly.** Import the module by its full name and give it a short alias: `import U = AugurFormal.Utils`. A model names only its own rules, built on the package's.
3. **A fact the package does not state** about its own definition goes in one local file of such facts (a `FormalFacts.dfy` model), never beside a copy of the definition. A local lemma means the package does not prove it yet.
4. **Exact, not nearly.** A package lemma replaces a local one only when it states the same thing. One that is weaker (one direction of an equivalence, a `char` where yours takes an `int`) does not; keep yours until the package states it, and say so upstream ([What goes upstream](#what-goes-upstream)).
5. **A swap that slows a proof** gets the steps it needs; the copy does not come back.

## Set up

Once per repo, for a TypeScript repo proved with LemmaScript (the README, "Commands: checking your own models"; [getting-started.md](getting-started.md) has the LemmaScript half):

1. Install it as a devDependency, on its latest release: `pnpm add -D @simpleapps-com/augur-formal`.
2. Pin the tools at the repo root: `.dafny-version` holding `4.11.0` and `.z3-version` holding `5.1.0` (the versions `doo/manifest.json` names). A command that proves refuses any other release of Dafny; a build of the pinned release that prints its commit (`4.11.0+…`) is accepted. On macOS, `brew install dafny`, then check `dafny --version` against the pin: Homebrew installs its current version, and has deprecated [the formula](https://formulae.brew.sh/formula/dafny), to be disabled on 2027-11-10 (`brew info dafny`, read 2026-12-23). On Linux ARM64, for which Dafny publishes no build, install it as a .NET 8 tool: `dotnet tool install --global dafny --version 4.11.0` (the README, "What you need").
3. Write `augur-formal.json` at the root:

   ```json
   {
     "models": "models",
     "links": "links",
     "scopes": ["@your-scope/"],
     "lemmascript": { "lists": "root", "linkNames": "free" }
   }
   ```

   `models` is the models folder from the root, `links` the links folder inside it, `scopes` the package scopes counted as your own code. `lemmascript.lists` is `root` for one `LemmaScript-files.txt` at the root, or `workspaces` for one per workspace; `linkNames` is `free` for any link name, or `workspace` for `<workspace>-<path under src>.dfy`. Add `"coverage": { "baseline": "proof-coverage.json" }` to measure coverage, run `augur-formal-coverage --update` once to write the baseline, and add `augur-formal-coverage` to the `proofs` script ([Coverage's exceptions](#coverages-exceptions)).

4. The scripts in `package.json`:

   ```json
   "proofs": "lsc gen-check --backend=dafny && augur-formal-lsc-check && augur-formal-verify",
   "proofs:model": "augur-formal-verify models/*.dfy",
   "proofs:z3": "augur-formal-z3"
   ```

5. Install the pinned Z3 once per clone: `pnpm proofs:z3`. It unpacks Z3 into `<git common dir>/augur-formal/z3/`, beside the gate's store of passes, where every worktree of the clone finds it. The gate needs a git checkout for both. It installs for macOS and Linux, x64 and ARM64; on Linux ARM64 it needs glibc 2.38 or newer (Ubuntu 24.04 has it, Debian 12 does not; the README, "Commands: checking your own models").
6. `models/Library.dfy`, holding every library file the models use ([Loading the library](#loading-the-library)).
7. Add the rule to the repo's always-loaded instructions (`CLAUDE.md` or a rule): models MUST use augur-formal's definitions and lemmas over local ones, and `pnpm proofs` MUST pass before submitting.

## Loading the library

The package ships its sources and prebuilt `.doo` files, and loads one way or the other, never both: both together fail with "Duplicate module name" (the README, "Using it").

- **Under the gate, include the sources.** `augur-formal-verify` runs Dafny on each model and link alone and passes no `--library`, so a model reaches the package by `include`.
- **One file holds the includes.** `models/Library.dfy` includes every package file the models use, by its path from `models/`, and each model includes `Library.dfy` and nothing from `node_modules` itself:

  ```dafny
  // models/Library.dfy: the augur-formal sources the models build on.
  include "../node_modules/@simpleapps-com/augur-formal/foundation/Utils.dfy"
  include "../node_modules/@simpleapps-com/augur-formal/foundation/Scans.dfy"
  include "../node_modules/@simpleapps-com/augur-formal/standards/Timestamps.dfy"
  ```

  ```dafny
  // models/Orders.dfy
  include "Library.dfy"

  module Orders {
    import U = AugurFormal.Utils
  }
  ```

  A file the package moves in a release (2026.12.17 moved `Utils.dfy` from `utils/` to `foundation/`) is then changed in one place. An included file is resolved, not verified again.

- **A link reaches the package through the models it includes**, and imports the modules it names itself (`import FormalUtils = AugurFormal.Utils`). A link MUST include only its one code file and models, so the gate's one-code-file check holds.
- **Generated code never names the package.** A proved `.ts`'s `.dfy` MUST NOT import an `AugurFormal` module: `augur-formal-lsc-check` verifies it without the library. The code proves its own scans; the link proves them equal to the package's.
- **Without the gate**, a plain `dafny verify` can load the `.doo` files instead: one `--library` per file, every file `doo/manifest.json` lists, in its order, with `--unicode-char:false --allow-deprecation` and the pinned Z3's `--solver-path`. A repo uses one way, not both.

## The commands

| Command | Does |
|---------|------|
| `pnpm proofs` | `lsc gen-check` (regenerate, check each `.dfy` adds only), `augur-formal-lsc-check` (verify each proved file's `.dfy`), then `augur-formal-verify` (the gate) |
| `augur-formal-verify` | Structure checks, then every model and link, each in its own run, large links split by line range, under a resource limit. A run whose files have not changed since it passed is skipped |
| `augur-formal-verify <files…>` | Only those files, without the structure checks: `models/*.dfy` for the models alone, one link while working on it |
| `augur-formal-verify --no-cache` | Every run again. Rarely needed: a change to a file, anything it includes, the tool versions or the gate's flags already re-runs what it affects. Use it only to confirm a change to the proof setup from scratch |
| `augur-formal-verify --part i/n` | Only part i of n of the runs, to split a full run across machines or jobs |
| `augur-formal-verify --each` | Prints every run's line, not only failures |
| `augur-formal-verify --analyze-proofs` | Audits for vacuous proofs: a `requires` nothing needs, a proof that holds only because its assumptions contradict |
| `augur-formal-verify --resources` | The heaviest proofs by resource count, to find the one to split |
| `augur-formal-lsc-check` | After `lsc gen-check`: verifies only the proved files whose generated Dafny changed |
| `augur-formal-layers` | The layers report: counts, then `augur-formal-layers <report>` lists one (below) |
| `augur-formal-coverage [--list] [--update]` | Proof coverage per folder of code, failing when a figure drops below the baseline |
| `augur-formal-z3` | Installs the pinned Z3 for the clone |

While working, run `pnpm proofs`: the cache makes it verify only what changed. One lemma alone: `dafny verify` with the gate's flags and `--filter-symbol <Name>` on its file.

**The layers report** finds what belongs elsewhere. Its lists: `copies`, `renamed`, `bodies` (the same body under another contract), `shared`, `cited`, `backlog` (standards cited with no model), `agreements`, `patterns`, `wrappers` (a definition that only forwards to another), `unused`, `repeated` (one value defined twice), `includes`; any other word lists the declarations that fit a lower layer whose names contain it (`augur-formal-layers :` lists them all). `--check` fails when a count rises above `layers-baseline.json` beside the models; `--update` writes the baselines, only ever lower.

Read each finding before acting on it:

- A **wrapper** or **unused** helper is removed, or, when it states a rule the code checks in an unproved shell, linked: the shell then calls a proved rule.
- **Same bodies** over different record types (`r.id` on three datatypes) are not one function: Dafny cannot share one over unrelated datatypes, and a key function passed to a package lemma must be named. Seen in use (augur-plugins, 2026-12-21).
- A **repeated value** in two unrelated rules stays two values when joining them would tie one rule to the other's changes.
- A declaration that **fits a lower layer** is first checked against the installed package; one it does not have goes upstream.

### Coverage's exceptions

`augur-formal-coverage` also fails on a contract or a body proved in two folders, and on proved code whose Dafny holds a real number, since JavaScript rounds and the proof does not (the README, "Coverage's exceptions"; 2026.12.27 or later). For each one it reports:

1. SHOULD fix it first: prove the shared function once in a package both import; replace a real with whole numbers (`ms - now < 86400000`, not `(ms - now) / 86400000 < 1`).
2. Where it has to stay, MUST list it under `coverage` in `augur-formal.json` with a true reason: `keptContracts` and `keptBodies` for a repeat (a function copied whole needs an entry in both; the report prints each key, ready to copy), `realAllowed` for a real (`<file> <function>`). Good reasons: "each plugin is installed alone, with only its own folder"; "compares a percent and does no arithmetic".

### The audit's marks

`augur-formal-verify --analyze-proofs` counts a finding as intended, and does not fail on it, when its line is marked (the README, "The audit's two marks"):

- **A `requires` a called function needs:** the analysis ignores what a called function requires. MUST take the clause out and run the gate first: when the gate passes, delete the clause; when it fails, put it back and end its line with `// needed: <what requires it>`.
- **A real proof by contradiction:** `assert {:contradiction} …;`. MUST read the proof first: a lemma whose own `requires` contradict each other proves nothing, and is fixed, never marked. SHOULD then prove it directly, which needs no mark: state what is true of every case instead of assuming the bad one. Seen in use (augur-plugins, 2026-12-24): `if StartsWithAt(s, "claude", k) { … }` became `if k + 6 <= |s| { assert s[k..k + 6][0] == s[k]; … }`, and `if g :| Circle(g) { … }` became `forall g ensures !Circle(g) { … }`.

A project SHOULD run the audit at the end of its `proofs` script once it passes: `… && augur-formal-verify && augur-formal-verify --analyze-proofs`. Its passes are cached like the gate's.

## What the gate checks

The gate is stricter than a plain `dafny verify` (the README, and its `augur-formal-verify` script):

- **Structure**: no `assume`, `{:axiom}`, `{:verify false}` or `expect` in hand-written Dafny; one code include per link; every premise a link assumes is proved by some link lemma; no hand-added trusted construct in a generated `.dfy`; no local optional datatype (use `Foundation.Option`).
- **The pinned Z3**, never the one bundled with Dafny.
- **`--manual-lemma-induction`**: a lemma gets no automatic induction; a recursive proof calls itself.
- **A resource limit of 2e8 per proof**, the same on every machine, unlike a time limit.
- **LemmaScript's check keeps its 30 s limit** per function.
- **A cache of passes** by a hash of each file, everything it includes, the tool versions and the gate's flags, in the git common dir.
- **A link over 60 s is reported as slow.**

## When only the gate fails

A proof that passes a plain `dafny verify` and fails the gate held only because the solver happened to find the step. The fix is always to give it the step, never a higher limit and never a weaker spec. Seen in use (augur-plugins, moving to the gate, 2026-12-21):

- **A literal indexed through a set** (`forall k :: k in {0, 1, 3} ==> T[k] == 'd'`): assert the indexes one by one (`assert T[0] == 'd' && T[1] == 'd' && …`).
- **A loop that builds a result** (`out + f_fun_spec(s, j) == f_fun_spec(s, i)`) over the 30 s limit: in each branch, assert the spec's one-step unfolding and the regrouping, `(out + x) + f_fun_spec(s, j') == out + (x + f_fun_spec(s, j'))`.
- **A link that runs out of resources**: split it into a helper lemma per step, and prove once the small fact it needs again and again (the code's `hasAt` equal to `Utils.StartsWithAt` for a non-empty word).
- **A link whose context drowns it** (the definitions it reaches unfold, though the lemmas it calls already state them): `hide *;` then `reveal` only the definitions the step walks through. Each fact it hid must then come from a lemma call or an `assert`.
- **A package name that moved**: the error is `unresolved identifier`; find the name's new module in the installed sources and import that (2026.12.17 moved the `Utils` scan tests from `ScanInstances` to `UtilsScanInstances`).

## Upgrading

On each augur-formal release, in one change:

1. Compare the releases before installing: `npm pack @simpleapps-com/augur-formal@latest` into a scratch folder, unpack it, and `diff -rq` the installed package against it for the files that changed. Then read the changes themselves (`diff -ru`): the README's first, then each file `Library.dfy` includes, then any new module in an area the models cover.
2. Install the latest: `pnpm add -D @simpleapps-com/augur-formal@latest`.
3. Run `pnpm proofs`, and fix every failure as [When only the gate fails](#when-only-the-gate-fails) says. A moved file changes in `Library.dfy` only.
4. Check every local fact file and every `augur-formal-layers :` candidate against the new release, and replace each local lemma the package now proves with the package's, then delete the local one. If a model or link changed, run `pnpm proofs` again.
5. Update the project's own text about the package (rules, wiki, skills, comments) where the README's changes made it wrong: search it for the package's name, `.doo`, and each command, flag and module the README's changes touch. No check finds this.

A `.dafny-version` change waits for a release built with that Dafny: a `.doo` loads only in the Dafny that built it.

## What goes upstream

augur-formal's own repo is where a general fact belongs; a project never edits its installed copy. With the user's yes, file an issue there (the `repo` skill's `/repo issue`) for:

- a local lemma about a package definition that the package does not state, or states only nearly;
- a helper the layers report places in a lower layer;
- a standard a model cites that the package has no model of (the `backlog` report);
- a defect in a command or report.

Name the lemma, its statement, the file it lives in, and why the project needs it; until the release lands, the local lemma stays.
