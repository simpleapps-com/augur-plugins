# Project

This repo's own musts. Each links the wiki section that explains it.

- MUST NOT commit anything private: this repo is public. The banned-strings check runs on every commit and push, and a missing or empty list blocks the commit ([Development](../../../wiki/Development.md#banned-strings-check)).
- Code MUST be TypeScript: no Python, no new JavaScript. Exceptions: tool configs (`*.config.mjs`), `scripts/check-banned-strings.sh`, the `cld` launcher (`plugins/augur-build/skills/launcher/scripts/cld`), and the JavaScript Dafny generates from a proved model, with the `bignumber.cjs` it needs, never edited by hand (`plugins/augur-build/skills/spec-proven-design/scripts/*.cjs`, `specs/*.cjs`) ([Proofs](../../../wiki/Proofs.md#rules)).
- `@simpleapps-com/augur-*` dev packages MUST be on their latest release, never pinned to match another repo ([Development](../../../wiki/Development.md#quality)).
- A plugin's version lives only in its `plugin.json`; `marketplace.json` has none (AP-2-4, AP-2-5 in `specs/AP-2.md`; [Plugin-Format](../../../wiki/Plugin-Format.md#versioning)).
- `clones/` holds read-only references to other repos, maintained by their own projects: MUST NOT edit, install into, branch, or run tools in them. No check covers them.
