# Work Habits

- MUST do exactly what was asked: no extra features, no refactoring beyond the request.
- MUST read the error output before guessing at a cause.
- MUST fix every failing check or build met along the way. There is no "pre-existing issue": no skipping, no "not from our changes".
- MUST stay inside the project folder. Its layout: `repo/` (the code repo), `wiki/` (the wiki, its own git repo), `wip/` (work files), `tmp/` (scratch), and `clones/` (other repos, read-only). Other repos are read through `clones/<name>`, MUST NOT be read by a path into another project folder, and a blocked read outside is the boundary working, not an obstacle.
- A skill's files MUST be read from the base directory the Skill tool names for that skill, or from `repo/plugins/<plugin>/skills/<skill>/` for a plugin this repo builds. MUST NOT search the plugin cache (`~/.claude/plugins/`) for a skill's text: a cached copy can be another version, or another plugin's skill.
- After the work: MUST report what changed, suggest `/code quality` if it is unchecked, then stop. MUST NOT suggest committing, pushing or opening a PR; the user starts those.
- MUST NOT end a turn waiting on an answer unless the question is in the visible reply, word for word; MUST NOT refer to reasoning, which the user cannot see. MUST finish all work that does not need the user before ending a turn, with or without a question: they hand work over so that they can leave it. A long session is no reason to stop. MUST then say what was assumed, and ask.

Load Skill("work-habits") for the detail.
