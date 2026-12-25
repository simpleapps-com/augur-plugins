---
paths:
  - "**/models/**"
  - "**/specs/**"
  - "**/scripts/rules.ts"
  - "**/plugins/*/scripts/**"
  - "**/plugins/*/skills/*/scripts/**"
  - "**/LemmaScript-files.txt"
---

# Proofs

- MUST write the model first, then the proved code, then the link in `models/links/`. MUST NOT use `assume` or `{:axiom}` in hand-written Dafny.
- Every proved file MUST be listed in `LemmaScript-files.txt`.
- augur-formal's proofs come first: a model or link MUST use the package's definition or lemma wherever one states the same thing, never a local copy, and on each augur-formal upgrade MUST replace and delete every local lemma (the `augur-formal-layers :` list, and `models/FormalFacts.dfy` when there is one) the new release proves.
- MUST verify with `pnpm proofs`: it re-runs only the proofs whose files changed. MUST NOT force a full re-run, except after a change to the proof setup. A proof MUST get the step it needs, never a higher time or resource limit.
- `pnpm run specs` writes a spec's lemmas and proves nothing: MUST NOT call a rule proved until `pnpm proofs` passes. A planted fault counts only when the model without it passes in the same run.
- After an `lsc regen` merge, MUST verify the resolved `.dfy` before any other step: a merge can repeat a declaration outside its conflict marks.

Detail: [Proofs](../../../wiki/Proofs.md). Load Skill("lemma-driven-design") for the method.
