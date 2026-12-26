// This repo's own specs: they pass, and a copy broken once for each rule fails that rule. Dafny is
// not needed: `pnpm proofs` runs `generate` with the real one.
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import {
  cpSync,
  existsSync,
  mkdirSync,
  mkdtempSync,
  readdirSync,
  readFileSync,
  rmSync,
  writeFileSync,
} from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { after, test } from "node:test";
import { fileURLToPath } from "node:url";

import { checkExamples } from "../plugins/augur-build/skills/spec-proven-design/scripts/spec-check.ts";
import { runSpec } from "../plugins/augur-build/skills/spec-proven-design/scripts/spec-cli.ts";
import { readSpec } from "../plugins/augur-build/skills/spec-proven-design/scripts/spec-file.ts";
import { Rules } from "../plugins/augur-build/skills/spec-proven-design/scripts/spec-rules.ts";
import { runSpecs } from "./specs.ts";

const REPO = fileURLToPath(new URL("..", import.meta.url));
const AP1 = readSpec(join(REPO, "specs/AP-1.md"));
const RULES = new Rules(join(REPO, "specs/ap1.cjs"));

const tmp = mkdtempSync(join(tmpdir(), "specs-test-"));
after(() => rmSync(tmp, { recursive: true, force: true }));

let copies = 0;

const MARKETPLACE = ".claude-plugin/marketplace.json";
/** What AP-6 reads: `CLAUDE.md` and the rules. */
const INSTRUCTIONS = ".claude";
/** What AP-2, AP-3 and AP-4 read in a plugin, with the one file a hook runs. */
const JUDGED = [
  "commands",
  "skills",
  ".claude-plugin/plugin.json",
  ".lsp.json",
  ".mcp.json",
  "README.md",
  "hooks/hooks.json",
  "scripts/worktree.ts",
];

/** A copy with AP-1 as its only AP spec: a test of AP-1's rules is as true on it, and much faster. */
function copy(): string {
  const root = wholeCopy();
  for (const file of readdirSync(join(root, "specs")))
    if (/^AP-(?!1\.)/.test(file)) rmSync(join(root, "specs", file));
  // They cite the rules of the specs just removed
  rmSync(join(root, INSTRUCTIONS), { recursive: true });
  assert.equal(runSpec(["index", join(root, "specs")]).code, 0);
  return root;
}

/** A copy of this repo's specs, their models and what they judge, to break. */
function wholeCopy(): string {
  const root = join(tmp, String(++copies));
  cpSync(join(REPO, "specs"), join(root, "specs"), { recursive: true });
  mkdirSync(join(root, "models"));
  for (const file of readdirSync(join(REPO, "models")).filter((name) =>
    /^(Ap\d|Spd1\.)/.test(name),
  ))
    cpSync(join(REPO, "models", file), join(root, "models", file));
  cpSync(join(REPO, MARKETPLACE), join(root, MARKETPLACE));
  for (const part of ["CLAUDE.md", "rules"])
    cpSync(join(REPO, INSTRUCTIONS, part), join(root, INSTRUCTIONS, part), { recursive: true });
  for (const name of readdirSync(join(REPO, "plugins")))
    for (const part of JUDGED) {
      const from = join(REPO, "plugins", name, part);
      if (existsSync(from)) cpSync(from, join(root, "plugins", name, part), { recursive: true });
    }
  return root;
}

function edit(path: string, from: string, to: string): void {
  const text = readFileSync(path, "utf8");
  assert.ok(text.includes(from), `${path} holds ${from}`);
  writeFileSync(path, text.replace(from, to));
}

/** The report on a copy, its index written again so that only the break is found. */
function reportOn(root: string, ...args: string[]) {
  assert.equal(runSpec(["index", join(root, "specs")]).code, 0);
  return runSpecs(root, ["check", ...args]);
}

/** A second spec, with one rule that says what `said` says. */
function add(root: string, id: string, said: string, front = "status: draft\napproved_by:"): void {
  writeFileSync(
    join(root, "specs", `${id}.md`),
    `---\nid: ${id}\nversion: 2026.12.1\nupdated_at: 2026-12-24T00:00:00Z\n${front}\ndepends_on:\n---\n
# ${id}: Another

### ${id}-1 A name

It MUST run.

- **Applies to:** all.
- **Reason:** it stopped once.
${said}- **Review:** Nothing.

\`\`\`json
{ "good": { "runs": true }, "broken": { "runs": false } }
\`\`\`
`,
  );
  writeFileSync(join(root, "specs", `${id}.json`), '{ "examples": {}, "bugs": {}, "excuses": {} }');
}

const blocked = ({ code, output }: { code: number; output: string }, id: string): void => {
  assert.match(output, new RegExp(`blocks: ${id} `));
  assert.equal(code, 1);
};

test("this repo's specs pass, against SPD-1 and against AP-1", () => {
  const { code, output } = runSpecs(REPO, ["check", "--verbose"]);
  assert.equal(code, 0, output);
  assert.match(output, /^SPD-1\.md \(approved\): ok$/m);
  assert.match(output, /^AP-1\.md \(\w+\): ok$/m);
  assert.match(output, /^AP-1 [\d.]+: ok$/m);
  assert.match(output, /^AP-2 [\d.]+: ok$/m);
  assert.match(output, /^AP-3 [\d.]+: ok$/m);
});

test("the JavaScript gives AP-1's examples the answers Dafny proved", () => {
  checkExamples(AP1, RULES);
  assert.deepEqual(RULES.numbers(), ["1", "2", "3", "4", "5", "7", "8"]);
});

test("a copy of AP-1 that breaks SPD-1 is blocked: AP-1 extends it", () => {
  const root = copy();
  edit(join(root, "specs/AP-1.md"), `version: ${AP1.version}`, "version:");
  blocked(reportOn(root), "SPD-1-3");
  const noReason = copy();
  const reason = "- **Reason:** a rule's id says whose rule it is, wherever it is read.\n";
  edit(join(noReason, "specs/AP-1.md"), reason, "");
  blocked(reportOn(noReason), "SPD-1-24");
});

test("AP-1-1: a version that is no CalVer blocks, which SPD-1 alone would let through", () => {
  const root = copy();
  edit(join(root, "specs/AP-1.md"), `version: ${AP1.version}`, "version: 1.4.0");
  const report = reportOn(root);
  blocked(report, "AP-1-1");
  assert.match(report.output, /^AP-1\.md \(\w+\): ok$/m);
});

test("AP-1-2: a spec with another prefix blocks", () => {
  const root = copy();
  add(root, "ABC-1", "");
  blocked(reportOn(root), "AP-1-2");
});

test("AP-1-3: a proved rule nobody gathers facts for blocks, until its spec is retired", () => {
  const root = copy();
  const proof = "- **Proof:** it runs.\n";
  add(root, "AP-9", proof);
  const model = "module AP9 {\n  predicate R1(runs: bool) { runs }\n}\n";
  writeFileSync(join(root, "models/Ap9.dfy"), model);
  blocked(reportOn(root), "AP-1-3");
  add(root, "AP-9", proof, "status: retired\napproved_by: person");
  const { output } = reportOn(root);
  assert.doesNotMatch(output, /AP-1-3 /);
  // Its generated files are still wanted: AP-1-5 names both, which were never made
  assert.match(output, /specs\/ap9\.cjs: \{"recorded":"no file"/);
  assert.match(output, /models\/Ap9Examples\.dfy: \{"recorded":"no file"/);
});

test("AP-1-4: a spec that only one of the two has checked does not conform", () => {
  assert.equal(RULES.holds("4", { heldTo: ["SPD-1", "AP-1"] }, "x"), true);
  assert.equal(RULES.holds("4", { heldTo: ["SPD-1"] }, "x"), false);
  assert.equal(RULES.holds("4", { heldTo: ["AP-1"] }, "x"), false);
});

test("AP-1-5: a model or a spec that moved on without its generated files blocks", () => {
  const root = copy();
  edit(join(root, "models/Ap1.dfy"), "// The model of AP-1", "// A model of AP-1");
  const model = reportOn(root);
  blocked(model, "AP-1-5");
  assert.match(model.output, /specs\/ap1\.cjs: /);
  assert.doesNotMatch(model.output, /Ap1Examples\.dfy: /);

  const edited = copy();
  edit(join(edited, "models/Ap1Examples.dfy"), "2026.01.1", "2026.13.1");
  const lemmas = reportOn(edited);
  blocked(lemmas, "AP-1-5");
  assert.match(lemmas.output, /models\/Ap1Examples\.dfy: /);
});

test("AP-1-7: a rule repeated word for word on a page or in a comment blocks", () => {
  const { text } = AP1.rules.find(({ number }) => number === "2")!;
  const root = copy();
  const says = (file: string, page: string) => {
    mkdirSync(join(root, file, ".."), { recursive: true });
    writeFileSync(join(root, file), page);
    const report = reportOn(root);
    rmSync(join(root, file));
    return report;
  };
  const half = text.lastIndexOf(" ");
  const wrapped = `${text.slice(0, half)}\n// ${text.slice(half + 1)}`;
  for (const [file, page] of [
    ["README.md", `# A\n\nFirst. ${text} Then more.\n`],
    ["README.md", `- One.\n- ${text}\n- It MAY rest.\n`],
    ["README.md", `| A | ${text} |\n`],
    [".claude/rules/a.md", `${text}\n`],
    ["scripts/a.ts", `// ${wrapped}\nconst a = 1;\n`],
  ] as const)
    blocked(says(file, page), "AP-1-7");
  for (const page of [`Every id MUST be short, AP-1-2 says.\n`, `\`\`\`\n${text}\n\`\`\`\n`])
    assert.equal(says("README.md", page).code, 0);
});

test("AP-1-8: a page or script that cites no rule in use blocks; an example does not", () => {
  // Its own parent folder, since the wiki is beside the repo
  const placed = (): string => {
    const root = join(tmp, `placed-${++copies}`, "repo");
    cpSync(copy(), root, { recursive: true });
    return root;
  };
  const write = (root: string, file: string, text: string): void => {
    mkdirSync(join(root, file, ".."), { recursive: true });
    writeFileSync(join(root, file), text);
  };
  const cites = (file: string, text: string) => {
    const root = placed();
    write(root, file, text);
    return reportOn(root);
  };
  for (const file of ["README.md", ".claude/rules/a.md", "scripts/a.ts", "../wiki/A.md"]) {
    const report = cites(file, "See AP-1-1, SPD-1-3 and AP-1-99.\n");
    blocked(report, "AP-1-8");
    assert.ok(report.output.includes(file), report.output);
    assert.equal(cites(file, "See AP-1-1 and SPD-1-3.\n").code, 0);
  }
  blocked(cites("README.md", "See SPD-1-99.\n"), "AP-1-8");
  assert.equal(cites("README.md", "```\nAP-1-99\n```\n").code, 0);
  assert.equal(cites("scripts/a.test.ts", "// AP-1-99\n").code, 0);

  // A retired spec's rules are not in use
  const root = placed();
  add(root, "AP-9", "", "status: retired\napproved_by: person");
  write(root, "README.md", "See AP-9-1.\n");
  blocked(reportOn(root), "AP-1-8");
});

test("with no wiki beside the repo, the check says its pages were not looked at", () => {
  const said =
    /^no wiki beside this repo: its pages were not checked \(AP-1-7, AP-1-8, AP-5, AP-6\)$/m;
  const root = copy();
  assert.match(reportOn(root).output, said);
  const beside = join(tmp, `placed-${++copies}`);
  cpSync(root, join(beside, "repo"), { recursive: true });
  mkdirSync(join(beside, "wiki"));
  assert.doesNotMatch(reportOn(join(beside, "repo")).output, said);
});

test("with no list of banned strings, the check says that nothing was checked for them", () => {
  const said = /^no list of banned strings beside this repo: .* \(AP-5-4, AP-6-13\)$/m;
  const beside = join(tmp, `placed-${++copies}`);
  cpSync(copy(), join(beside, "repo"), { recursive: true });
  assert.match(reportOn(join(beside, "repo")).output, said);
  mkdirSync(join(beside, ".simpleapps"));
  writeFileSync(join(beside, ".simpleapps/banned-strings.txt"), "zebra\n");
  assert.doesNotMatch(reportOn(join(beside, "repo")).output, said);
});

test("a marketplace, a plugin, a skill or a rule that breaks its spec blocks the check", () => {
  const root = wholeCopy();
  const before = runSpecs(root, ["check"]);
  assert.equal(before.code, 0, before.output);
  edit(join(root, MARKETPLACE), '"name": "augur"', '"name": "augur-plugins"');
  mkdirSync(join(root, "plugins/augur-api/bin"));
  mkdirSync(join(root, "plugins/augur-api/skills/none"));
  rmSync(join(root, INSTRUCTIONS, "rules/git-safety.md"));
  const report = runSpecs(root, ["check"]);
  blocked(report, "AP-2-2");
  blocked(report, "AP-3-7");
  // A draft judges too
  blocked(report, "AP-4-1");
  blocked(report, "AP-6-5");
});

test("an index left behind blocks", () => {
  const root = copy();
  edit(join(root, "specs/index.json"), "What an AP spec is", "What it was");
  blocked(runSpecs(root, ["check"]), "SPD-1-33");
});

test("what cannot run is never a pass: exit code 2, and the reason", () => {
  const says = (root: string, args: string[], message: RegExp): void => {
    const { code, output } = runSpecs(root, args);
    assert.equal(code, 2);
    assert.match(output, message);
  };
  for (const args of [[], ["fly"], ["toString"]]) says(REPO, args, /^usage:/);
  says(REPO, ["check", "--since", "nowhere"], /git knows no revision nowhere/);
  says(join(tmp, "none"), ["check"], /no such folder/);

  const noRules = copy();
  rmSync(join(noRules, "specs/ap1.cjs"));
  says(noRules, ["check"], /ap1\.cjs: no such file; run "pnpm run specs"/);
  const noSpec = copy();
  rmSync(join(noSpec, "specs/AP-1.md"));
  says(noSpec, ["check"], /AP-1\.md: no such file/);
  const noMarketplace = wholeCopy();
  rmSync(join(noMarketplace, MARKETPLACE));
  says(noMarketplace, ["check"], /marketplace\.json: missing, or not a JSON object/);
});

test("a fault in the script itself is not hidden", () => {
  const root = copy();
  writeFileSync(join(root, "specs/ap1.cjs"), "throw new TypeError('broken');\n");
  assert.throws(() => runSpecs(root, ["check"]), TypeError);
});

test("generate runs on every spec with a proof, and says so when Dafny is not installed", () => {
  const root = copy();
  add(root, "AP-9", "");
  const path = process.env.PATH;
  process.env.PATH = tmp;
  try {
    const { code, output } = runSpecs(root, ["generate", "--check"]);
    assert.equal(code, 2);
    assert.match(output, /SPD-1\.md: Dafny could not translate/);
    assert.match(output, /AP-1\.md: Dafny could not translate/);
    assert.doesNotMatch(output, /AP-9/);
  } finally {
    process.env.PATH = path;
  }
  assert.ok(existsSync(join(root, "specs/ap1.cjs")));
});

test("run directly, it prints the report and sets the exit code", () => {
  const run = (...args: string[]) =>
    spawnSync(process.execPath, [join(REPO, "scripts/specs.ts"), ...args], { encoding: "utf8" });
  const pass = run("check");
  assert.equal(pass.status, 0, pass.stderr);
  assert.match(pass.stdout, /^AP-1 [\d.]+: ok$/m);
  assert.equal(run().status, 2);
});
