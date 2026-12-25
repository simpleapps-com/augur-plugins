# Bash Simplicity

Why: plumbing raises a permission prompt, and the user may not see it for a long time while the work waits. A simple command runs at once.

- MUST run one command per Bash call, with no shell plumbing: no `;`, `&&`, `|`, `$()`, backticks, arrays, loops, `2>&1`, `echo $?`, or inline interpreters (`node -e`, `python -c`). The tool already captures output and exit codes.
- Paths in a command MUST be relative to the project folder (`repo/src`, `wiki/Home.md`) and stay inside it: one that looks outside the project prompts.
- Files: SHOULD use the Read, Edit and Write tools; `cat`, `head`, `tail` and `sed` MAY be used when simpler (a `sed -n` line range, a one-line `sed -i` in one file). SHOULD use Edit for exact or multi-line replacements.
- Search: MUST use the Grep and Glob tools when they are in the tool list; otherwise `grep -rn` (or `rg`) with one plain literal pattern (no `\|`, no `-E` groups: one search per name), and `find` or `ls`, still one command each: no pipes to `head`, no chained `find -exec grep`.
- An argument that holds `$` MUST be in single quotes. After a script rewrites files, MUST check what it wrote before any other step.
- Scratch files (commit messages, PR bodies) MUST go in the project-level `tmp/`, never `repo/tmp/`, and be removed after use. From `git -C repo`, a message file is `../tmp/<file>`.
- MUST NOT use `kill`, `pkill` or `lsof` to stop a process: MUST stop a background task with TaskStop; a process the session did not start is the user's to stop.

Load Skill("bash-simplicity") for the detail.
