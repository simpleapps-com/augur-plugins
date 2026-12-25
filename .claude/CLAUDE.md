# augur-plugins

The `augur` Claude plugin marketplace (public repo). Plugins live in `plugins/<name>/`, listed in `.claude-plugin/marketplace.json`. This repo's musts are in `.claude/rules/project.md`.

## Quick reference

- Setup, once per clone: `pnpm --dir repo install` (installs the dev tools and the lefthook git hooks)
- Quality: `pnpm --dir repo quality` (format, lint, typecheck, knip, tests at 100% coverage, `scripts/validate.ts`, the specs in `specs/`). Pre-push and CI run it
- Proofs: `pnpm --dir repo proofs` (needs Dafny, and the pinned Z3 from `pnpm --dir repo proofs:z3` once per clone; a re-run verifies only what changed); the models alone: `pnpm --dir repo proofs:model`
- Validate: `pnpm --dir repo run plugin:validate` (`claude plugin validate . --strict`; CI runs the same, and any warning fails). Per plugin: `claude plugin validate repo/plugins/<name> --profile directory`. Mods also: `claude plugin test repo/plugins/<name>`
- Scripts run as `node scripts/<name>.ts` (type stripping, no build)
- Versions: `plugins/<name>/.claude-plugin/plugin.json` (AP-2-5, AP-3-3)
- Banned strings: `scripts/check-banned-strings.sh`, run by the lefthook hooks (`lefthook.yml`) on pre-commit and pre-push, reads `{project}/.simpleapps/banned-strings.txt` (never committed)

## The wiki

How this project works is on the wiki. Before work that the wiki covers, MUST read [Home](../../wiki/Home.md), which says what each page holds, and open the page for the work. The [sidebar](../../wiki/_Sidebar.md) lists every page.
