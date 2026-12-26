// AP-4's facts, judged by its generated rules: this repo's skills and commands meet every rule, and
// a copy broken once for each rule fails that rule. `specs.test.ts` runs the same through `check`.
import assert from "node:assert/strict";
import { cpSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import { after, test } from "node:test";
import { fileURLToPath } from "node:url";

import { checkFacts } from "../plugins/augur-build/skills/spec-proven-design/scripts/spec-check.ts";
import { readSpec } from "../plugins/augur-build/skills/spec-proven-design/scripts/spec-file.ts";
import { Rules } from "../plugins/augur-build/skills/spec-proven-design/scripts/spec-rules.ts";
import { skillFacts } from "./skill-facts.ts";

const REPO = fileURLToPath(new URL("..", import.meta.url));
const AP4 = readSpec(join(REPO, "specs/AP-4.md"));
const RULES = new Rules(join(REPO, "specs/ap4.cjs"));
const MEETS_ALL = `AP-4 ${AP4.version}: ok`;

/** Two skills, each with a command, reference files and the git safeguard they share. */
const COPIED = ["wiki", "rules"];
const SKILL = "skills/wiki/SKILL.md";
const COMMAND = "commands/wiki.md";

const tmp = mkdtempSync(join(tmpdir(), "skill-test-"));
after(() => rmSync(tmp, { recursive: true, force: true }));

function judge(root: string): { blocked: boolean; output: string } {
  const { blocked, lines } = checkFacts(AP4, RULES, skillFacts(root), true);
  return { blocked, output: lines.join("\n") };
}

let copies = 0;

/** A copy of two of augur-build's skills, and what a test changes in it. */
class Copy {
  readonly root = join(tmp, String(++copies));

  constructor() {
    for (const name of COPIED)
      for (const part of [`skills/${name}`, `commands/${name}.md`])
        cpSync(join(REPO, "plugins/augur-build", part), this.path(part), { recursive: true });
  }

  path(file: string): string {
    return join(this.root, "plugins/augur-build", file);
  }

  write(file: string, text: string): void {
    mkdirSync(dirname(this.path(file)), { recursive: true });
    writeFileSync(this.path(file), text);
  }

  remove(file: string): void {
    rmSync(this.path(file), { recursive: true });
  }

  /** `from` is the first match of a text or a pattern. */
  replace(file: string, from: string | RegExp, to: string): void {
    const before = readFileSync(this.path(file), "utf8");
    const now = before.replace(from, () => to);
    assert.notEqual(now, before, "the change changes something");
    this.write(file, now);
  }

  append(file: string, text: string): void {
    this.write(file, `${readFileSync(this.path(file), "utf8")}\n${text}\n`);
  }
}

function changed(change: (copy: Copy) => void) {
  const copy = new Copy();
  change(copy);
  return judge(copy.root);
}

function fails(id: string, change: (copy: Copy) => void): void {
  const { blocked, output } = changed(change);
  assert.match(output, new RegExp(`blocks: ${id} `));
  assert.equal(blocked, true);
}

const passes = (change: (copy: Copy) => void) => assert.equal(changed(change).output, MEETS_ALL);

test("this repo's skills and commands meet every rule, and so does the copy", () => {
  assert.equal(judge(REPO).output, MEETS_ALL);
  passes(() => {});
});

test("every rule with a proof has a case in this repo", () => {
  for (const [id, cases] of Object.entries(skillFacts(REPO))) assert.notEqual(cases.length, 0, id);
});

test("the frontmatter: its fields, and a file that has none", () => {
  for (const field of ["argument-hint", "when_to_use", "model"])
    fails("AP-4-1", (copy) => copy.replace(SKILL, "license: MIT", `license: MIT\n${field}: a`));
  fails("AP-4-1", (copy) => copy.replace(SKILL, /^description: .*\n/m, ""));
  fails("AP-4-1", (copy) => copy.replace(SKILL, "---\n", "\n---\n"));
  fails("AP-4-1", (copy) => copy.remove(SKILL));
  passes((copy) => copy.replace(SKILL, "license: MIT", "license: MIT\nmetadata:\n  author: a"));
});

test("the name: the folder's, plain, and with no reserved word", () => {
  const named = (name: string) => (copy: Copy) =>
    copy.replace(SKILL, "name: wiki", `name: ${name}`);
  fails("AP-4-2", named("wikis"));
  for (const name of ["-wiki", "wiki-", "wi--ki", "Wiki", "wi ki", "wi_ki", "a".repeat(65), ""])
    fails("AP-4-3", named(name));
  for (const name of ["claude-wiki", "wiki-anthropic"]) fails("AP-4-4", named(name));
  passes(named('"wiki"'));
});

test("the description: its length, on one line, and no angle brackets", () => {
  const described = (text: string) => (copy: Copy) => {
    for (const file of [SKILL, COMMAND])
      copy.replace(file, /^description: .*$/m, `description: ${text}`);
  };
  passes(described("a".repeat(1024)));
  fails("AP-4-5", described("a".repeat(1025)));
  fails("AP-4-5", described('" "'));
  fails("AP-4-6", described("Reads clones/<name>."));
  fails("AP-4-6", described(">-\n  Folded over two lines."));
  // Every line of one written over several is judged
  fails("AP-4-6", described("|-\n  Reads the clones.\n\n  Reads clones/<name>."));
  fails("AP-4-5", described(`Short.\n  ${"a".repeat(1025)}`));
  fails("AP-4-16", (copy) => copy.replace(SKILL, "\nlicense: MIT", "\n  And more.\nlicense: MIT"));
});

test("the body: lines and characters, without the frontmatter", () => {
  const body = (text: string) => (copy: Copy) => {
    const [front] = /^---\n[^]*?\n---\n/.exec(readFileSync(copy.path(SKILL), "utf8"))!;
    const kept = "## Where it runs\n<!-- shared:help -->\n<!-- /shared:help -->\n";
    copy.remove("skills/wiki/references");
    copy.write(SKILL, `${front}${kept}${text}`);
    copy.replace("skills/rules/SKILL.md", /(?<=<!-- shared:help -->)[^]*?(?=<!-- \/shared)/, "\n");
  };
  passes(body("a\n".repeat(496)));
  fails("AP-4-7", body("a\n".repeat(497)));
  passes(body("a".repeat(13_000)));
  fails("AP-4-7", body("a".repeat(14_000)));
});

test("reference files: named, there, and with contents when long", () => {
  const extra = "skills/wiki/references/deep/extra.md";
  fails("AP-4-8", (copy) => copy.write(extra, "# Extra\n"));
  const linked = (text: string) => (copy: Copy) => {
    copy.write(extra, text);
    copy.append(SKILL, "See [extra](references/deep/extra.md#part).");
  };
  passes(linked("# Extra\n"));
  fails("AP-4-9", (copy) => copy.append(SKILL, "See [none](references/none.md)."));
  fails("AP-4-9", (copy) => copy.append(SKILL, "See [rules](../rules/SKILL.md)."));
  fails("AP-4-9", (copy) => copy.append(SKILL, 'See [none](references/none.md "None").'));
  fails("AP-4-9", (copy) => copy.append(SKILL, "See [none](<references/none.md>)."));
  fails("AP-4-9", (copy) => copy.append(SKILL, "See [none][n].\n\n[n]: references/none.md"));
  passes((copy) => copy.append(SKILL, 'See [load](references/load.md "Load").'));
  passes((copy) =>
    copy.append(
      SKILL,
      "[a](https://a.example/b) [b](#help) `[c](none.md)`\n\n````md\n[d](none.md)\n```\n[e](none.md)\n````",
    ),
  );
  const lines = "line\n".repeat(110);
  fails("AP-4-10", linked(`# Extra\n\n## Part\n${lines}`));
  fails("AP-4-10", linked(`# Extra\n\n## Part\n\n## Contents\n${lines}`));
  fails("AP-4-10", linked(`# Extra\n\n\`\`\`md\n## Contents\n\`\`\`\n${lines}`));
  passes(linked(`# Extra\n\n## Contents\n\n## Part\n${lines}`));
  passes(linked("line\n".repeat(100)));
});

test("a connector's tool is not called by its long name", () => {
  fails("AP-4-11", (copy) => copy.append(SKILL, "Call `mcp__claude_ai_Example__list`."));
  passes((copy) => copy.append("skills/wiki/references/load.md", "`mcp__plugin_example__list`"));
  passes((copy) => copy.append(SKILL, "Call `__init__`."));
});

test("shared blocks: help is there, and every copy is closed and the same", () => {
  fails("AP-4-12", (copy) => {
    copy.replace(SKILL, "<!-- shared:help -->", "");
    copy.replace(SKILL, "<!-- /shared:help -->", "");
  });
  fails("AP-4-13", (copy) => copy.replace(SKILL, "## Help\n", "## Help\n\nMore.\n"));
  fails("AP-4-13", (copy) =>
    copy.append(
      "skills/wiki/references/load.md",
      "<!-- shared:help -->\nother\n<!-- /shared:help -->",
    ),
  );
  fails("AP-4-14", (copy) => copy.replace(SKILL, "<!-- /shared:help -->", "<!-- /shared:halp -->"));
  fails("AP-4-14", (copy) =>
    copy.append("skills/wiki/references/load.md", "<!-- shared:git-safeguard -->"),
  );
});

test("a command: its skill, its description, its hint, and handing over", () => {
  fails("AP-4-15", (copy) =>
    copy.write("commands/other.md", readFileSync(copy.path(COMMAND), "utf8")),
  );
  fails("AP-4-15", (copy) => copy.write("commands/deep/orphan.md", "Nothing here.\n"));
  fails("AP-4-16", (copy) => copy.replace(COMMAND, /^description: .*$/m, "description: Wiki."));
  fails("AP-4-17", (copy) => copy.replace(COMMAND, " | help]", "]"));
  fails("AP-4-17", (copy) => copy.replace(COMMAND, /^argument-hint: .*\n/m, ""));
  fails("AP-4-18", (copy) => copy.replace(COMMAND, "`$ARGUMENTS`", "own"));
  fails("AP-4-18", (copy) => copy.replace(COMMAND, "Use the `wiki` skill", "Use the wiki"));
  fails("AP-4-18", (copy) => copy.append(COMMAND, "Then use the `rules` skill."));
  fails("AP-4-18", (copy) => copy.append(COMMAND, 'Load Skill("augur-build:rules").'));
  passes((copy) => copy.append(COMMAND, 'Load Skill("augur-build:wiki").'));
  passes((copy) => copy.write("commands/notes.txt", "Not a command."));
});

test("no skill folder is an error, never a pass", () => {
  assert.throws(() => skillFacts(join(tmp, "none")), /no skill folder/);
});

test("AP-4-19: beside a connector, a skill is listed, and has the block when it changes live data", () => {
  const listed = (list: string | undefined) => (copy: Copy) => {
    copy.write(".mcp.json", "{}");
    if (list === undefined) return;
    mkdirSync(join(copy.root, "specs"));
    writeFileSync(join(copy.root, "specs/live-data-skills.json"), list);
  };
  const says = (wiki: string) =>
    `{ "augur-build/wiki": { "changes": "${wiki}" }, "augur-build/rules": { "changes": "no" } }`;
  passes(listed(says("no")));
  fails("AP-4-19", listed(says("yes")));
  fails("AP-4-19", listed(undefined));
  fails("AP-4-19", listed('{ "augur-build/rules": { "changes": "no" } }'));
  passes((copy) => {
    listed(says("yes"))(copy);
    copy.append(SKILL, "<!-- shared:live-data -->\nAsk.\n<!-- /shared:live-data -->");
  });
});

test("AP-4-20: a skill has a section on where it runs", () => {
  fails("AP-4-20", (copy) => copy.replace(SKILL, "## Where it runs", "## Surfaces"));
});
