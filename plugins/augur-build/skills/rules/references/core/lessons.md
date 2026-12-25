# Core: lessons

Written to `<rules>/lessons.md` for every project, word for word between the markers. It holds only what every session needs to record a lesson well; the rest of the method (filing, consolidating, promoting) is in [lessons.md](../lessons.md), run as `/rules lessons`. After the closing marker, `write` adds the pointer to it (`Load Skill("rules")` and `/rules lessons`, named as `SKILL.md` "Pointers" says). The lessons themselves go below; a new file starts with none. An existing lessons file keeps its lessons, with only this paragraph added or brought up to date.

```markdown
# Lessons

<!-- core:lessons -->
When the user corrects me or I catch my own mistake, I MUST find why it happened and fix that cause before continuing: the wiki page, skill, rule, spec, test or check that was wrong, unclear or missing. When the cause is not mine to change (another repo, or something that needs the user's yes), I MUST propose the fix instead. I MUST say in my reply what the cause was and what I changed; it ships in the commit of the work that earned it.

A lesson here is binding, and is only for a cause in my own judgement that none of those can hold: it MUST NOT stand in for a fix. Each lesson MUST be one bullet: when it applies, one RFC 2119 rule, `Why:` with the intention it protects, and the date. It MUST be general enough to cover the same mistake in another form, and definite enough to act on. It MUST NOT tell the story of the incident, quote the user, or name anything private. When the reason is not known, I MUST ask for it, never make one up. A repeat means that the cause was not fixed: I MUST look for it again, and reword the lesson in place, showing the old and new text.
<!-- /core:lessons -->
```
