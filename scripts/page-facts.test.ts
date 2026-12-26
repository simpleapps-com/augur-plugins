// AP-5's facts, judged by its generated rules: this repo's README, and the wiki when it is beside the
// repo, meet every rule; a small repo and wiki broken once for each rule fail that rule.
import assert from "node:assert/strict";
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import { after, test } from "node:test";
import { fileURLToPath } from "node:url";

import { checkFacts } from "../plugins/augur-build/skills/spec-proven-design/scripts/spec-check.ts";
import { readSpec } from "../plugins/augur-build/skills/spec-proven-design/scripts/spec-file.ts";
import { Rules } from "../plugins/augur-build/skills/spec-proven-design/scripts/spec-rules.ts";
import { pageFacts } from "./page-facts.ts";

const REPO = fileURLToPath(new URL("..", import.meta.url));
const AP5 = readSpec(join(REPO, "specs/AP-5.md"));
const RULES = new Rules(join(REPO, "specs/ap5.cjs"));
const URL_ = "https://github.com/simpleapps-com/augur-plugins";

const tmp = mkdtempSync(join(tmpdir(), "page-test-"));
after(() => rmSync(tmp, { recursive: true, force: true }));

let copies = 0;

function judge(root: string): { blocked: boolean; output: string } {
  const { blocked, lines } = checkFacts(AP5, RULES, pageFacts(root), true);
  return { blocked, output: lines.join("\n") };
}

const SHIPS = "<!-- repo-release: pr -->\n<!-- repo-deploy: none -->\n";
const CHECKS = "<!-- code-checks: quality -->\n";

const LINKS = "[[Mods]] [[Deployment]] [[Development]] [[Testing]]";

/** A repo with a wiki beside it, by their files. `undefined` leaves a file out. */
const WHOLE = {
  "repo/README.md": "# Readme\n\nSee [a spec](specs/A.md).\n",
  "repo/specs/A.md": "# A\n",
  "repo/plugins/augur-build/skills/code/SKILL.md":
    "| `code-checks` | `Development.md` | found | the checks |\n| `code-dev-script` | `Testing.md` | `dev` | it |\n",
  "repo/plugins/augur-build/skills/repo/SKILL.md":
    "| `repo-release` | (none) | how |\n| `repo-deploy` | (none) | how |\n",
  "repo/plugins/augur-build/skills/wiki/SKILL.md":
    "| `wiki-token-budget` | `200` | a |\n| `wiki-token-budget-reason` | (none) | b |\n| `wiki-required-pages` | `Deployment, Testing` | c |\n",
  "wiki/Deployment.md": SHIPS,
  "wiki/Development.md": CHECKS,
  "wiki/Testing.md": "<!-- code-dev-script: dev -->\n",
  "repo/specs/rule-words.json": '{ "wiki/Home.md": 1 }',
  "wiki/Home.md": `# Home\n\n## Two words\n\nIt MUST run. See ${LINKS}.\n`,
  "wiki/Mods.md": "# Mods\n",
  "wiki/_Sidebar.md": `[[Home]] ${LINKS}\n`,
};

function placed(files: Record<string, string | undefined>): string {
  const beside = join(tmp, String(++copies));
  for (const [file, text] of Object.entries({ ...WHOLE, ...files })) {
    if (text === undefined) continue;
    mkdirSync(dirname(join(beside, file)), { recursive: true });
    writeFileSync(join(beside, file), text);
  }
  return join(beside, "repo");
}

const MEETS_ALL = `AP-5 ${AP5.version}: ok`;

function meets(files: Record<string, string | undefined>): void {
  assert.equal(judge(placed(files)).output, MEETS_ALL);
}

function fails(files: Record<string, string | undefined>, id: string, where: string): void {
  const { blocked, output } = judge(placed(files));
  assert.match(output, new RegExp(`blocks: ${id} `));
  assert.ok(output.includes(`${where}: `), output);
  assert.equal(blocked, true);
}

test("this repo's README and wiki meet every rule, and so does the small one", () => {
  assert.equal(judge(REPO).output, MEETS_ALL);
  meets({});
});

test("AP-5-1: a wiki link leads to a page and a heading", () => {
  const home = (text: string) => ({ "wiki/Mods.md": `# Mods\n\n${text}\n` });
  for (const text of [
    "[[Home]] [[the start|Home]] [[Home#two-words]] [[two|Home#two-words]]",
    "[[Two Words]]",
    `[a](${URL_}/wiki) [b](${URL_}/wiki/Home#two-words) [c](Home) [d](#mods)`,
    "[a]\n\n[a]: Home#two-words",
    `[a](https://example.com/None) [b](mailto:a@example.com) [c](${URL_}/issues/1) [d](${URL_}#readme)`,
    "`[[None]]` and ``[[None]] ` ``\n\n```\n[[None]]\n```",
  ])
    meets({
      ...home(text),
      "wiki/Two-Words.md": "# T\n",
      "wiki/_Sidebar.md": `${WHOLE["wiki/_Sidebar.md"]} [[Two-Words]]`,
      "wiki/Home.md": `${WHOLE["wiki/Home.md"]} [[Two-Words]]`,
    });
  for (const text of [
    "[[None]]",
    "[[home]]",
    "[[Home|None]]",
    "[[Home#none]]",
    `[a](${URL_}/wiki/None)`,
    "[a](None)",
    "[a](#none)",
    "[a]\n\n[a]: None",
  ])
    fails(home(text), "AP-5-1", "wiki/Mods.md");
});

test("AP-5-1: a link to a file or folder of the repo, from the wiki and from the README", () => {
  const mods = (path: string) => ({ "wiki/Mods.md": `# Mods\n\n[a](${URL_}/${path})\n` });
  for (const path of ["blob/main/specs/A.md#a", "tree/main/specs", "tree/main/specs#install"])
    meets(mods(path));
  fails(mods("blob/main/specs/B.md"), "AP-5-1", "wiki/Mods.md");
  fails(mods("blob/main/specs/a.md"), "AP-5-1", "wiki/Mods.md");

  const readme = (link: string) => ({ "repo/README.md": `# Readme\n\n[a](${link})\n` });
  for (const link of [
    "./specs/A.md",
    "/specs/A.md",
    "specs",
    "specs/",
    "#readme",
    `${URL_}/wiki/Home#two-words`,
  ])
    meets(readme(link));
  for (const link of ["specs/B.md", "../wiki/Home.md", "#none", `${URL_}/wiki/None`])
    fails(readme(link), "AP-5-1", "README.md");
  // What is installed is not the repo's own
  fails(
    { ...readme("node_modules/a/README.md"), "repo/node_modules/a/README.md": "" },
    "AP-5-1",
    "README.md",
  );
});

test("AP-5-1: a heading is named as GitHub names it", () => {
  const named = (heading: string, anchor: string): void =>
    meets({ "wiki/Mods.md": `# Mods\n\n## ${heading}\n\n[[Mods#${anchor}]]\n` });
  // The three published on our own wiki, and GitHub's own example
  named("Plugin entry vs plugin.json", "plugin-entry-vs-pluginjson");
  named("`.mcp.json` fields", "mcpjson-fields");
  named("Banned-strings check", "banned-strings-check");
  named("This'll be a Section About the Letter Θ!", "thisll-be-a-section-about-the-letter-θ");
  named("See [the docs](https://example.com)", "see-the-docs");
  meets({ "wiki/Mods.md": "# Mods\n\n## A\n\n## A\n\n[[Mods#a]] [[Mods#a-1]]\n" });
  fails({ "wiki/Mods.md": "# Mods\n\n```\n## A\n```\n\n[[Mods#a]]\n" }, "AP-5-1", "wiki/Mods.md");
});

test("AP-5-2: every page is in the sidebar and on Home, but those that start with _", () => {
  fails({ "wiki/New.md": "# New\n" }, "AP-5-2", "wiki/_Sidebar.md");
  const sidebar = { "wiki/_Sidebar.md": `[[Home]] [[New]] ${LINKS}\n` };
  fails({ ...sidebar, "wiki/New.md": "# New\n" }, "AP-5-2", "wiki/Home.md");
  fails({ "wiki/Home.md": undefined }, "AP-5-2", "wiki/Home.md");
  fails({ "wiki/_Sidebar.md": undefined }, "AP-5-2", "wiki/_Sidebar.md");
  meets({ "wiki/_Footer.md": "SimpleApps\n", "wiki/image.png": "" });
});

test("AP-5-3: a page has no more rule words than its number; a page with none has 0", () => {
  fails({ "wiki/Home.md": "It MUST run. It MUST NOT stop.\n" }, "AP-5-3", "wiki/Home.md");
  for (const word of ["MUST", "SHALL", "SHOULD", "MAY", "REQUIRED", "RECOMMENDED", "OPTIONAL"]) {
    fails({ "wiki/Mods.md": `# Mods\n\nIt ${word} run.\n` }, "AP-5-3", "wiki/Mods.md");
    fails({ "repo/README.md": `It ${word} run.\n` }, "AP-5-3", "README.md");
  }
  // A stray backtick hides nothing past its own paragraph
  fails({ "wiki/Mods.md": "A ` here.\n\nIt MUST run.\n\nA ` there.\n" }, "AP-5-3", "wiki/Mods.md");
  fails({ "repo/specs/rule-words.json": undefined }, "AP-5-3", "wiki/Home.md");
  meets({ "wiki/Home.md": `# Home\n\n${LINKS}\n` });
  meets({ "wiki/Mods.md": "It must run, as `MUST` says. MUSTARD.\n\n```\nMUST\n```\n" });
});

const home = (settings: string, links = LINKS) => ({
  "wiki/Home.md": `# Home\n\n## Two words\n\n${links}\n\n${settings}\n`,
});
const LONG = "word ".repeat(200);

const LIST = "# ours\n\nZebra Corp\n";

test("AP-5-4: a page with a banned string blocks, in code and in capitals too, and is not shown", () => {
  const list = { ".simpleapps/banned-strings.txt": LIST };
  meets({ ...list, "wiki/Mods.md": "# ours\n" });
  for (const text of ["# A\n\nFor zebra corp.\n", "# A\n```\nZEBRA CORP\n```\n"]) {
    fails({ ...list, "wiki/Mods.md": text }, "AP-5-4", "wiki/Mods.md");
    const { output } = judge(placed({ ...list, "wiki/Mods.md": text }));
    assert.match(output, /wiki\/Mods\.md: \{"lines":\[3\]\}/);
    assert.doesNotMatch(output, /zebra/i);
    // With no list there is nothing to look for
    meets({ "wiki/Mods.md": text });
  }
});

test("AP-5-12: a code block over three lines is mentioned", () => {
  const block = (lines: number) => ({
    "wiki/Mods.md": `# A\n\n\`\`\`\n${"a\n".repeat(lines)}\`\`\`\n`,
  });
  meets(block(3));
  const { blocked, output } = judge(placed(block(4)));
  assert.equal(blocked, false);
  assert.match(output, /quiet: AP-5-12 .*\n {6}wiki\/Mods\.md, code block 1: \{"lines":4\}/);
});

test("AP-5-5 and AP-5-6: the wiki fits its budget, and a raised one has a reason", () => {
  const raised = "<!-- wiki-token-budget: 900 -->";
  const reason = "<!-- wiki-token-budget-reason: A large catalogue -->";
  fails({ "wiki/Mods.md": LONG }, "AP-5-5", "wiki");
  // Code blocks and backticks are loaded too, so they count
  fails({ "wiki/Mods.md": `\`\`\`\n${LONG}\n\`\`\`\n` }, "AP-5-5", "wiki");
  meets({ ...home(`${raised}\n${reason}`), "wiki/Mods.md": LONG });
  meets(home("<!-- wiki-token-budget: 199 -->"));
  fails(home("<!-- wiki-token-budget: 20 -->"), "AP-5-5", "wiki");
  fails(home(raised), "AP-5-6", "wiki/Home.md");
  // What is no number leaves the default, as in the skill
  fails(
    { ...home(`<!-- wiki-token-budget: lots -->\n${reason}`), "wiki/Mods.md": LONG },
    "AP-5-5",
    "wiki",
  );
});

test("AP-5-7: the required pages are there", () => {
  const testing = {
    "wiki/Testing.md": undefined,
    "wiki/_Sidebar.md": "[[Home]] [[Mods]] [[Deployment]] [[Development]]",
  };
  fails(testing, "AP-5-7", "wiki");
  const others = "[[Mods]] [[Deployment]] [[Development]]";
  meets({ ...testing, ...home("<!-- wiki-required-pages: Deployment -->", others) });
  meets({ ...testing, ...home("<!-- wiki-required-pages: none -->", others) });
  fails(home("<!-- wiki-required-pages: Mods, Design -->"), "AP-5-7", "wiki");
  fails({ "wiki/Home.md": undefined }, "AP-5-7", "wiki");
  fails({ "wiki/_Sidebar.md": undefined }, "AP-5-7", "wiki");
});

test("AP-5-8: a setting is one its skill reads from that page, once", () => {
  for (const text of [
    "<!-- repo-relase: pr -->",
    "<!-- repo-release: pr -->",
    "<!--rep-release:pr-->",
    "<!-- code-checks: a -->",
  ])
    fails(home(text), "AP-5-8", "wiki");
  fails({ "wiki/Deployment.md": `${SHIPS}<!-- repo-deploy: a -->` }, "AP-5-8", "wiki");
  meets(home("`<!-- repo-merge: a -->` <!-- shared:help --> <!-- a note -->"));
  meets(home("```\n<!-- repo-merge: a -->\n```"));
  // With no skill to read, no setting is known
  fails({ "repo/plugins/augur-build/skills/repo/SKILL.md": undefined }, "AP-5-8", "wiki");
  fails({ "repo/plugins/augur-build/skills/wiki/SKILL.md": undefined }, "AP-5-5", "wiki");
});

test("AP-5-9: the wiki says how the project ships", () => {
  fails({ "wiki/Deployment.md": "<!-- repo-release: pr -->" }, "AP-5-9", "wiki");
  fails({ "wiki/Deployment.md": "<!-- repo-deploy: none -->" }, "AP-5-9", "wiki");
  fails({ "wiki/Development.md": "# Development\n" }, "AP-5-9", "wiki");
});

test("with no wiki, the README is judged on what is here", () => {
  const alone = (readme: string | undefined): string => {
    const root = join(tmp, String(++copies), "repo");
    mkdirSync(root, { recursive: true });
    if (readme !== undefined) writeFileSync(join(root, "README.md"), readme);
    return root;
  };
  assert.equal(judge(alone(`# A\n\n[a](${URL_}/wiki/Any) [b](#a)\n`)).output, MEETS_ALL);
  assert.equal(judge(alone(undefined)).output, MEETS_ALL);
  const { output } = judge(alone("[a](specs/None.md) MUST\n"));
  assert.match(output, /blocks: AP-5-1 /);
  assert.match(output, /blocks: AP-5-3 /);
});
