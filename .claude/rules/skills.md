---
paths:
  - "**/plugins/*/skills/**"
  - "**/plugins/*/commands/**"
  - "**/plugins/*/.claude-plugin/plugin.json"
---

# Skills and Commands

- A skill and its command MUST meet the spec AP-4 (`specs/AP-4.md`; `pnpm --dir repo specs:check` names each rule one breaks). Two that are easy to miss: only six frontmatter fields (AP-4-1), and a changed skill description is changed in its command too (AP-4-16). A person reviews AP-4-19 to AP-4-21. How to write one: [Skill-Authoring](../../../wiki/Skill-Authoring.md).
- AP-4-21 (outside facts have a source) covers skills only. In a plugin's README too, a fact or piece of advice from outside this repo (a vendor's API, a threshold, a standard, a ranking claim) MUST link the page that states it, worded no stronger than that page, or say who saw or measured it ("seen in use", "measured", "the team's practice").
- A plugin's folder MUST meet the spec AP-3 (`specs/AP-3.md`; `pnpm --dir repo specs:check` names each rule it breaks). Two that are easy to miss: no top-level `bin/` in any plugin (AP-3-7), and `plugin.json` names commands by path only (AP-3-6). A person reviews that a plugin for every surface does not depend on hooks, agents or local MCP servers (AP-3-12).
