// AP-6's facts, judged by its generated rules: this repo's own instructions meet every MUST; a small
// repo broken once for each rule fails that rule.
import assert from "node:assert/strict";
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import { after, test } from "node:test";
import { fileURLToPath } from "node:url";

import { checkFacts } from "../plugins/augur-build/skills/spec-proven-design/scripts/spec-check.ts";
import { readSpec } from "../plugins/augur-build/skills/spec-proven-design/scripts/spec-file.ts";
import { Rules } from "../plugins/augur-build/skills/spec-proven-design/scripts/spec-rules.ts";
import { instructionFacts } from "./instruction-facts.ts";

const REPO = fileURLToPath(new URL("..", import.meta.url));
const AP6 = readSpec(join(REPO, "specs/AP-6.md"));
const RULES = new Rules(join(REPO, "specs/ap6.cjs"));
const SKILL = "repo/plugins/augur-build/skills/rules";

const tmp = mkdtempSync(join(tmpdir(), "instruction-test-"));
after(() => rmSync(tmp, { recursive: true, force: true }));

let copies = 0;

const judge = (root: string) => {
  const { blocked, lines } = checkFacts(AP6, RULES, instructionFacts(root), true);
  return { blocked, output: lines.join("\n") };
};

const core = (name: string, text: string): string =>
  `# ${name}\n\n<!-- core:${name} -->\n${text}\n<!-- /core:${name} -->\n`;

/** A project by its files. `undefined` leaves a file out. */
const WHOLE = {
  "repo/.claude/CLAUDE.md":
    "# Demo\n\n[Home](../../wiki/Home.md) [all](../../wiki/_Sidebar.md) [b](#a) [c](https://a.com)\n",
  "repo/.claude/rules/bash-simplicity.md": "# Bash\n",
  "repo/.claude/rules/git-safety.md": `${core("git-safety", "Ask.\n\n- No force.")}Ours.\n`,
  "repo/.claude/rules/lessons.md": "# Lessons\n",
  "repo/.claude/rules/no-memory.md": "# No\n",
  "repo/.claude/rules/subagent-briefing.md": "# Brief\n",
  "repo/.claude/rules/verify-before-asserting.md": "# Verify\n",
  "repo/.claude/rules/work-habits.md": "# Work\n\n[two](../../../wiki/Home.md#two-words)\n",
  "repo/.claude/rules/proofs.md":
    '---\npaths:\n  - "**/models/**"\n  - "**/*.ts"\n---\n\n# Proofs\n',
  [`${SKILL}/SKILL.md`]:
    "<!-- shared:git-safeguard -->\n- No force.\n<!-- /shared:git-safeguard -->\n",
  [`${SKILL}/references/core/git-safety.md`]: core("git-safety", "Ask.\n\n[git safeguard]"),
  [`${SKILL}/references/core/tldr-last.md`]: core("tldr-last", "Last."),
  "wiki/Home.md": "# Home\n\n## Two words\n",
  "wiki/_Sidebar.md": "[[Home]]\n",
};

type Files = Record<string, string | undefined>;

function placed(files: Files): string {
  const beside = join(tmp, String(++copies));
  for (const [file, text] of Object.entries({ ...WHOLE, ...files })) {
    if (text === undefined) continue;
    mkdirSync(dirname(join(beside, file)), { recursive: true });
    writeFileSync(join(beside, file), text);
  }
  return join(beside, "repo");
}

const MEETS_ALL = `AP-6 ${AP6.version}: ok`;

const meets = (files: Files): void => assert.equal(judge(placed(files)).output, MEETS_ALL);

function fails(files: Files, id: string, where: string): void {
  const { blocked, output } = judge(placed(files));
  assert.match(output, new RegExp(`blocks: ${id} `));
  assert.ok(output.includes(`${where}: `), output);
  assert.equal(blocked, true);
}

/** A SHOULD is mentioned and does not block. */
function mentions(files: Files, id: string): void {
  const { blocked, output } = judge(placed(files));
  assert.match(output, new RegExp(`${id} `));
  assert.equal(blocked, false);
}

const MAIN = "repo/.claude/CLAUDE.md";
const rule = (name: string): string => `repo/.claude/rules/${name}.md`;

test("this repo's instructions meet every MUST, and the small ones meet every rule", () => {
  const { blocked, output } = judge(REPO);
  assert.equal(blocked, false, output);
  meets({});
});

test("AP-6-1: a CLAUDE.md is under 200 lines, in either place", () => {
  const long = (lines: number): string => `${WHOLE[MAIN]}${"line\n".repeat(lines - 3)}`;
  meets({ [MAIN]: long(199) });
  fails({ [MAIN]: long(200) }, "AP-6-1", ".claude/CLAUDE.md");
  fails({ "repo/CLAUDE.md": long(200) }, "AP-6-1", "CLAUDE.md");
});

test("AP-6-2: CLAUDE.md links the wiki's Home and sidebar", () => {
  for (const page of ["Home", "_Sidebar"])
    fails({ [MAIN]: `[a](../../wiki/${page}.md)\n` }, "AP-6-2", "CLAUDE.md");
  fails({ [MAIN]: undefined }, "AP-6-2", "CLAUDE.md");
  meets({ "wiki/New.md": "# New\n" });
});

test("AP-6-14: a lesson has its rule, its why and its date", () => {
  const lessons = (text: string) => ({ [rule("lessons")]: `# Lessons\n\n${text}\n` });
  meets(
    lessons(
      "- When asked, MUST answer. Why: they act on it. (2026-12-24)\n- MAY. Why: b. (2026-01-02, #7)",
    ),
  );
  for (const text of [
    "- When asked, answer. Why: they act on it. (2026-12-24)",
    "- When asked, MUST answer. (2026-12-24)",
    "- When asked, MUST answer. Why: they act on it.",
  ])
    fails(lessons(text), "AP-6-14", ".claude/rules/lessons.md:3");
});

test("AP-6-3: a relative link leads to a file and a heading", () => {
  const work = rule("work-habits");
  for (const link of ["../../../wiki/None.md", "../../../wiki/home.md", "../../../wiki/Home.md#no"])
    fails({ [work]: `[a](${link})\n` }, "AP-6-3", ".claude/rules/work-habits.md");
  fails({ [work]: "[a](../../specs/None.md)\n" }, "AP-6-3", ".claude/rules/work-habits.md");
  meets({ [work]: "[a](git-safety.md) `[b](none.md)`\n" });
});

test("AP-6-4: a core is the skill's, and a project's lines go after it", () => {
  const where = ".claude/rules/git-safety.md";
  fails({ [rule("git-safety")]: core("git-safety", "Ask.\n\n- Some force.") }, "AP-6-4", where);
  fails({ [rule("git-safety")]: "# Git\n\nAsk.\n" }, "AP-6-4", where);
  fails({ [rule("git-safety")]: "<!-- core:git-safety -->\nAsk.\n" }, "AP-6-4", where);
  const skills = `${SKILL}/references/core/git-safety.md`;
  fails({ [rule("git-safety")]: "# Git\n", [skills]: "# No marks\n" }, "AP-6-4", where);
  meets({ [rule("tldr-last")]: core("tldr-last", "Last.") });
  fails(
    { [rule("tldr-last")]: core("tldr-last", "First.") },
    "AP-6-4",
    ".claude/rules/tldr-last.md",
  );
});

test("AP-6-5: the seven needed rules are there", () => {
  for (const name of [
    "bash-simplicity",
    "lessons",
    "no-memory",
    "subagent-briefing",
    "verify-before-asserting",
    "work-habits",
  ])
    fails({ [rule(name)]: undefined }, "AP-6-5", ".claude/rules");
  const none = Object.keys(WHOLE).filter((file) => file.startsWith("repo/.claude/rules/"));
  const files = Object.fromEntries(none.map((file) => [file, undefined]));
  fails(files, "AP-6-5", ".claude/rules");
  fails(files, "AP-6-4", ".claude/rules/git-safety.md");
});

test("AP-6-6 and AP-6-7: only paths, and each pattern from any folder", () => {
  const front = (text: string) => ({ [rule("proofs")]: `---\n${text}\n---\n\n# Proofs\n` });
  const where = ".claude/rules/proofs.md";
  fails(front('path: "**/a"'), "AP-6-6", where);
  const inner = { "repo/.claude/rules/api/a.md": '---\npath: "**/a"\n---\n' };
  fails(inner, "AP-6-6", ".claude/rules/api/a.md");
  fails(front('paths:\n  - "**/a"\n  - b/**'), "AP-6-7", where);
  fails(front('paths: "**/a, b/**"'), "AP-6-7", where);
  meets(front("paths: '**/a, **/b'"));
});

test("AP-6-8: a rule has at most 300 words, but a core and the lessons", () => {
  const words = (count: number): string => "word ".repeat(count);
  meets({ [rule("proofs")]: `---\npaths: "**/a"\n---\n${words(300)}` });
  mentions({ [rule("proofs")]: words(301) }, "AP-6-8");
  meets({ [rule("git-safety")]: `${WHOLE["repo/.claude/rules/git-safety.md"]}${words(400)}` });
  meets({ [rule("lessons")]: words(400) });
});

test("AP-6-9: an AGENTS.md is imported", () => {
  const agents = { "repo/AGENTS.md": "# Agents\n" };
  fails(agents, "AP-6-9", "CLAUDE.md");
  fails({ ...agents, [MAIN]: `${WHOLE[MAIN]}\`@AGENTS.md\`\n` }, "AP-6-9", "CLAUDE.md");
  fails({ "repo/.claude/AGENTS.md": "# Agents\n" }, "AP-6-9", "CLAUDE.md");
  meets({ ...agents, [MAIN]: `${WHOLE[MAIN]}\n@../AGENTS.md\n` });
});

const WORK = ".claude/rules/work-habits.md";
const work = (text: string): Files => ({ [rule("work-habits")]: `# Work\n\n${text}\n` });

test("AP-6-12: no version, and no path of one machine", () => {
  for (const text of ["It is v1.4.0.", "`2026.12.1`", "In `/Users/me/repo`.", "(/home/me)"])
    fails(work(text), "AP-6-12", WORK);
  for (const text of [
    "(2026-12-24)",
    "`~/.claude/plugins/`",
    "RFC 2119, 1.3 tokens",
    "```\n1.4.0\n```",
  ])
    meets(work(text));
});

test("AP-6-13: no banned string, where there is a list", () => {
  const list = { ".simpleapps/banned-strings.txt": "zebra\n" };
  fails({ ...list, ...work("For Zebra.") }, "AP-6-13", WORK);
  meets({ ...list, ...work("For a client.") });
  meets(work("For Zebra."));
});

test("AP-6-17: a soft word is no key word", () => {
  for (const text of [
    "Prefer `sed`.",
    "Always try to verify.",
    "Verify if possible.",
    "Avoid `sed`.",
  ])
    fails(work(text), "AP-6-17", WORK);
  meets(work("MUST verify. It is preferred. Never write `prefer`."));
});

test("with no wiki, its links are not judged", () => {
  meets({ "wiki/Home.md": undefined, "wiki/_Sidebar.md": undefined });
});
