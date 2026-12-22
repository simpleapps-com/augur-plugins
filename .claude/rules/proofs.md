---
paths:
  - "**/models/**"
  - "**/scripts/rules.ts"
  - "**/plugins/*/scripts/**"
  - "**/plugins/*/skills/*/scripts/**"
  - "**/LemmaScript-files.txt"
---

# Proofs

- Model first, then the proved code, then the link in `models/links/`. MUST NOT use `assume` or `{:axiom}` in hand-written Dafny.
- Every proved file MUST be listed in `LemmaScript-files.txt`.
- augur-formal's proofs come first: a model or link MUST use the package's definition or lemma wherever one states the same thing, never a local copy, and on each augur-formal upgrade MUST replace and delete every local lemma (the `augur-formal-layers :` list, and `models/FormalFacts.dfy` when there is one) the new release proves.
- Verify with `pnpm proofs`: it re-runs only the proofs whose files changed. A proof gets the step it needs, never a higher time or resource limit.

Detail: [Proofs](../../../wiki/Proofs.md). Load Skill("lemma-driven-design") for the method.
