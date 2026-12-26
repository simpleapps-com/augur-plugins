// The spec-proven-design skill's checker, on SPD-1 itself and on one broken copy for each rule, and
// its generator, on a small spec with its own prefix. The generator's calls to Dafny are replaced by
// a stand-in on PATH, so these tests need none; `pnpm proofs` runs the real one.
import assert from "node:assert/strict";
import { execFileSync, spawnSync } from "node:child_process";
import {
  chmodSync,
  cpSync,
  existsSync,
  mkdirSync,
  mkdtempSync,
  readFileSync,
  rmSync,
  writeFileSync,
} from "node:fs";
import { tmpdir } from "node:os";
import { delimiter, join } from "node:path";
import { after, test } from "node:test";
import { fileURLToPath } from "node:url";

import { checkExamples } from "../../plugins/augur-build/skills/spec-proven-design/scripts/spec-check.ts";
import { runSpec } from "../../plugins/augur-build/skills/spec-proven-design/scripts/spec-cli.ts";
import {
  readSpec,
  SPD1_PATH,
  spd1,
} from "../../plugins/augur-build/skills/spec-proven-design/scripts/spec-file.ts";
import {
  examplesText,
  modelMark,
  readModel,
} from "../../plugins/augur-build/skills/spec-proven-design/scripts/spec-generate.ts";
import {
  isJsonType,
  Rules,
} from "../../plugins/augur-build/skills/spec-proven-design/scripts/spec-rules.ts";

const REPO = fileURLToPath(new URL("../../", import.meta.url));
const SKILL = join(REPO, "plugins/augur-build/skills/spec-proven-design");
const MODEL = join(REPO, "models/Spd1.dfy");
const SPD1_JS = join(SKILL, "scripts/spd1.cjs");

const root = mkdtempSync(join(tmpdir(), "spec-test-"));
after(() => rmSync(root, { recursive: true, force: true }));

let folders = 0;
function folder(): string {
  const path = join(root, String(++folders));
  mkdirSync(path);
  return path;
}

/** A file made of parts, so each test changes one of them. */
const SAID = [
  "- **Applies to:** every order.",
  "- **Reason:** it went wrong once.",
  "- **Proof:** the value.",
  "- **Review:** Nothing.",
].join("\n");

function rule(id: string, text: string, good: unknown, broken: unknown, said = SAID): string {
  return `### ${id} A name\n\n${text}\n\n${said}\n\n\`\`\`json\n${JSON.stringify({ good, broken })}\n\`\`\`\n`;
}

const FRONT = {
  id: "ABC-1",
  version: "2026.1.1",
  updated_at: "2026-01-02T03:04:05Z",
  status: "draft",
  approved_by: "",
  depends_on: "",
};
const RULES = [
  rule("ABC-1-1", "A price MUST be positive.", { cents: 1 }, { cents: 0 }),
  rule("ABC-1-2", "A name SHOULD be short.", { name: "ab" }, { name: "abcdef" }),
];
const JSON_FILE = { examples: {}, bugs: {}, excuses: {} };

interface Parts {
  front?: Partial<typeof FRONT> | null;
  rules?: string[];
  json?: object | string | null;
  dir?: string;
  name?: string;
}

/** Writes a spec and its JSON file, and returns the spec's path. */
function write({ front = {}, rules = RULES, json = JSON_FILE, dir = folder(), name }: Parts = {}) {
  const fields = Object.entries({ ...FRONT, ...front }).map(([k, v]) => `${k}: ${v}`);
  const head = front === null ? "" : `---\n${fields.join("\n")}\n---\n\n`;
  const base = name ?? { ...FRONT, ...front }.id;
  const path = join(dir, `${base}.md`);
  writeFileSync(path, `${head}# A spec\n\n${rules.join("\n")}\n## Notes\n\nNot a rule.\n`);
  if (json !== null)
    writeFileSync(
      join(dir, `${base}.json`),
      typeof json === "string" ? json : JSON.stringify(json),
    );
  assert.equal(runSpec(["index", dir]).code, 0);
  return path;
}

const check = (path: string, ...args: string[]) => runSpec(["check", path, ...args]);

function blocks(parts: Parts, id: string, ...args: string[]): void {
  const { code, output } = check(write(parts), ...args);
  assert.match(output, new RegExp(`blocks: ${id} `));
  assert.equal(code, 1);
}

/** What every report without an earlier copy ends with. */
const NO_HISTORY = "  not checked: SPD-1-8, SPD-1-14, SPD-1-20, SPD-1-32";

test("SPD-1 passes the checker made from it", () => {
  const { code, output } = check(SPD1_PATH, "--verbose");
  assert.equal(code, 0, output);
  assert.equal(output, `SPD-1.md (approved): ok\n${NO_HISTORY}`);
});

test("the worked example's spec passes, and its lemmas can be generated", () => {
  const path = join(SKILL, "examples/CMD-1.md");
  assert.equal(check(path).code, 0);
  const model = readModel(join(SKILL, "examples/Cmd1.dfy"));
  assert.match(examplesText(readSpec(path), model, "Cmd1.dfy"), /lemma R1Broken2/);
});

test("the JavaScript gives SPD-1's examples the answers Dafny proved", () => {
  checkExamples(readSpec(SPD1_PATH), spd1);
  assert.equal(spd1.numbers().length, 36);
});

test("SPD-1's committed files are current: examples, rules and the shipped model", () => {
  const model = readModel(MODEL);
  const examples = examplesText(readSpec(SPD1_PATH), model, "Spd1.dfy");
  assert.equal(readFileSync(join(REPO, "models/Spd1Examples.dfy"), "utf8"), examples);
  assert.ok(readFileSync(SPD1_JS, "utf8").includes(modelMark(model)), "run `pnpm run specs`");
  assert.equal(
    readFileSync(join(SKILL, "specs/SPD-1.dfy"), "utf8"),
    model.text,
    "copy models/Spd1.dfy to specs/SPD-1.dfy",
  );
});

test("a well-formed spec with another prefix passes, and a rule may be retired", () => {
  const ok = check(write());
  assert.deepEqual(ok, {
    code: 0,
    // Outside a git repo, no copy of the spec can be looked for either
    output: `ABC-1.md (draft): ok\n${NO_HISTORY.replace("SPD-1-32", "SPD-1-32, SPD-1-35")}`,
  });
  const retired = "### ABC-1-3 (retired)\n\nIt MUST NOT blink.\n";
  assert.equal(check(write({ rules: [...RULES, retired] })).code, 0);
});

test("a broken copy fails the rule it breaks", () => {
  blocks({ front: null, name: "ABC-1" }, "SPD-1-1");
  blocks({ name: "first" }, "SPD-1-2");
  blocks({ front: { version: "" } }, "SPD-1-3");
  blocks({ front: { updated_at: "" } }, "SPD-1-5");
  blocks({ front: { updated_at: "2026-02-30T00:00:00Z" } }, "SPD-1-5");
  blocks({ front: { status: "final" } }, "SPD-1-6");
  blocks({ rules: [RULES[0]!, RULES[0]!] }, "SPD-1-7");
  blocks({ rules: [rule("ABC-1-1", "It runs.", {}, {})] }, "SPD-1-9");
  blocks({ rules: [rule("ABC-1-1", "It MUST run and SHOULD hop.", {}, {})] }, "SPD-1-9");
  blocks({ rules: ["### ABC-1-1\n"] }, "SPD-1-9");
  blocks({ rules: ["### ABC-1-1\n\nIt MUST run.\n"] }, "SPD-1-10");
  blocks({ rules: [rule("ABC-1-1", "It MUST run.", {}, undefined)] }, "SPD-1-10");
  blocks({ rules: [rule("ABC-1-1", "It MUST run.", undefined, {})] }, "SPD-1-10");
  blocks({ json: null }, "SPD-1-11");
  blocks({ json: { examples: {}, bugs: {} } }, "SPD-1-11");
  blocks({ json: { ...JSON_FILE, bugs: { "ABC-1-9": [] } } }, "SPD-1-11");
  blocks({ front: { depends_on: "ABC-2@1" } }, "SPD-1-13");
  blocks({ front: { status: "approved" } }, "SPD-1-15");
  blocks({ json: { ...JSON_FILE, excuses: { "ABC-1-1": " " } } }, "SPD-1-16");
  blocks({ json: { ...JSON_FILE, excuses: { "ABC-1-1": 7 } } }, "SPD-1-16");
  const [first = ""] = RULES;
  blocks({ rules: [first.replace(" A name", "")] }, "SPD-1-23");
  blocks({ rules: [first.replace("it went wrong once.", "")] }, "SPD-1-24");
  blocks({ rules: [first.replace("- **Applies to:** every order.\n", "")] }, "SPD-1-25");
  blocks({ rules: [rule("ABC-1-1", "It MUST run.", {}, {}, "")] }, "SPD-1-27");
  blocks({ rules: [first.replace("- **Review:** Nothing.", "")] }, "SPD-1-28");
  blocks({ front: { depends_on: "ABC-1@2026.1.1" } }, "SPD-1-30");
});

test("a difference is settled in one of four ways, and as excused only with an excuse", () => {
  const settled = (how: string, excuses = {}): Parts => ({
    json: {
      ...JSON_FILE,
      bugs: { "ABC-1-1": [{ found: "Item 7 was free.", settled: how }] },
      excuses,
    },
  });
  for (const how of ["fixed", "spec corrected", "issue #12"])
    assert.equal(check(write(settled(how))).code, 0);
  for (const how of ["", "later", "issue ", "excused"]) blocks(settled(how), "SPD-1-31");
  const excuses = { "ABC-1-1": "Item 7 is a free sample." };
  assert.equal(check(write(settled("excused", excuses))).code, 0);
});

test("specs that depend on each other in a circle block, however long the circle", () => {
  const dir = folder();
  const next = { "ABC-1": "ABC-2", "ABC-2": "ABC-3", "ABC-3": "ABC-1" };
  for (const [id, other] of Object.entries(next))
    write({ dir, front: { id, depends_on: `${other}@2026.1.1` }, rules: [] });
  const { code, output } = check(join(dir, "ABC-1.md"));
  assert.equal(code, 1);
  assert.equal(output.match(/blocks: SPD-1-30 /g)?.length, 3);
  // A retired spec depends on nothing any more, so it breaks the circle
  write({ dir, front: { id: "ABC-3", depends_on: "ABC-1@2026.1.1", ...RETIRED }, rules: [] });
  assert.doesNotMatch(check(join(dir, "ABC-1.md")).output, /SPD-1-30 /);
});

test("SPD-1-29: a spec whose rule is cited in a rule is a dependency; elsewhere it is a mention", () => {
  const [first = ""] = RULES;
  const cites = (from: string, to: string, front = {}): Parts => ({
    rules: [first.replace(from, to)],
    front,
  });
  blocks(cites("be positive.", "be positive, as ABC-WEB-9-4 says."), "SPD-1-29");
  blocks(cites("every order.", "every order of ABC-9-4."), "SPD-1-29");
  blocks(cites("the value.", "the value, by SPD-1-3."), "SPD-1-29");
  for (const [from, to] of [
    ["it went wrong once.", "ABC-9-4 needs it."],
    ["every order.", "every order since 2026-12-24, by ABC-1-1."],
  ] as const)
    assert.equal(check(write(cites(from, to))).code, 0);
  assert.equal(check(write(cites("every order.", "every order of ABC-9-4.", RETIRED))).code, 0);
  const dir = folder();
  write({ dir, front: { id: "ABC-9" }, rules: [] });
  const named = cites("every order.", "every order of ABC-9-4.", { depends_on: "ABC-9@2026.1.1" });
  assert.equal(check(write({ ...named, dir })).code, 0);
});

test("a mention of another spec pins nothing", () => {
  const mentions = rule("ABC-1-1", "A price MUST be positive.", {}, {}) + "\nSee ABC-9-1.\n";
  assert.equal(check(write({ rules: [mentions] })).code, 0);
});

test("SPD-1-27: a person's review is no proof, a proof to come is for a draft, and an excuse is for one rule", () => {
  const review = SAID.replace("- **Proof:** the value.\n", "").replace("Nothing.", "the wording.");
  const planned = SAID.replace("**Proof:**", "**Proof, not built yet:**");
  const two = (said: string) =>
    ["ABC-1-1", "ABC-1-2"].map((id) => rule(id, `${id} MUST be kind.`, {}, {}, said));
  const byReview = check(write({ rules: two(review) }));
  assert.equal(byReview.code, 1);
  assert.equal(byReview.output.match(/blocks: SPD-1-27 .* \[ABC-1-[12]\]/g)?.length, 2);

  assert.equal(check(write({ rules: two(planned) })).code, 0);
  const approved = { status: "approved", approved_by: "person" };
  blocks({ rules: two(planned), front: approved }, "SPD-1-27");
  assert.equal(check(write({ rules: two(review), front: RETIRED })).code, 0);

  const excuses = { "SPD-1-27": { "ABC-1-1": "The owner judges each name." } };
  const { code, output } = check(write({ rules: two(review), json: { ...JSON_FILE, excuses } }));
  assert.equal(code, 1);
  assert.match(output, /excused: SPD-1-27 .* \[ABC-1-1\]/);
  assert.match(output, /blocks: SPD-1-27 .* \[ABC-1-2\]/);
});

test("a rule with no built proof is listed, never passed, and its excuse is still shown", () => {
  const review = "- **Applies to:** all.\n- **Reason:** why.\n- **Review:** the wording.";
  const planned = review.replace(
    "- **Review",
    "- **Proof, not built yet:** the value.\n- **Review",
  );
  const rules = [
    rule("ABC-1-1", "A price MUST be positive.", { cents: 1 }, { cents: 0 }),
    rule("ABC-1-2", "A name MUST be kind.", { name: "ab" }, { name: "no" }, review),
    rule("ABC-1-3", "A name MUST be known.", { name: "ab" }, { name: "no" }, planned),
  ];
  const model = ABC_MODEL.replace(/ {2}predicate R2.*\n/, "");
  const excuses = { "ABC-1-2": "The name is a brand.", "ABC-1-3": "The list is not made yet." };
  const { dir, spec, args } = setup(model, { rules, json: { ...JSON_FILE, excuses } });
  assert.equal(withDafny(ABC_JS, () => runSpec(args)).code, 0);
  assert.doesNotMatch(readFileSync(join(dir, "E.dfy"), "utf8"), /R2|R3/);
  writeFileSync(join(dir, "facts.json"), "{}");
  const run = ["--js", join(dir, "abc1.cjs"), "--facts", join(dir, "facts.json")];
  const { code, output } = runSpec(["facts", spec, ...run]);
  assert.equal(code, 0);
  assert.match(output, /excused: ABC-1-2 A name \(MUST\).*\n {6}excuse: The name is a brand/);
  assert.match(output, /not checked: ABC-1-1\n {2}proof not built yet: ABC-1-3\n/);
  assert.match(output, /for a person to review: ABC-1-2$/);
  const covered = runSpec(["coverage", spec, ...run.slice(0, 2), "--code", dir]);
  assert.match(covered.output, /proof coverage: 1 of 3 rules/);
  assert.match(covered.output, /proof not built yet: ABC-1-3/);
});

test("the version scheme is the user's choice: SemVer never blocks, and is quiet until --verbose", () => {
  const path = write({ front: { version: "1.4.0" } });
  const plain = check(path);
  assert.equal(plain.code, 0);
  assert.doesNotMatch(plain.output, /SPD-1-4 /);
  const { code, output } = check(path, "--verbose");
  assert.equal(code, 0);
  assert.match(output, /quiet: SPD-1-4 .* \(SHOULD\).*\n {6}version: \{"version":"1\.4\.0"\}/);
});

test("an excused MUST is mentioned and does not block; an excuse not needed is reported", () => {
  const excuses = { "SPD-1-5": "The date was lost in an import." };
  const excused = check(write({ front: { updated_at: "" }, json: { ...JSON_FILE, excuses } }));
  assert.equal(excused.code, 0);
  assert.match(excused.output, /excused: SPD-1-5 .*\n {6}excuse: The date was lost/);
  const stale = check(write({ json: { ...JSON_FILE, excuses } }));
  assert.equal(stale.code, 0);
  assert.match(stale.output, /stale excuse: SPD-1-5/);
});

test("the rules on approval, and the two that protect them, cannot be excused", () => {
  const tried = (id: string, front: Partial<typeof FRONT> = {}): string => {
    const excuses = { [id]: "We do it differently here." };
    const { code, output } = check(write({ front, json: { ...JSON_FILE, excuses } }));
    assert.equal(code, 1);
    assert.match(output, /blocks: SPD-1-22/);
    assert.doesNotMatch(output, /excuse:/);
    return output;
  };
  assert.match(tried("SPD-1-15", { status: "approved" }), /blocks: SPD-1-15/);
  assert.match(tried("SPD-1-19", { status: "retired" }), /blocks: SPD-1-19/);
  tried("SPD-1-21");
  tried("SPD-1-22");
});

test("an SPD spec the checker does not apply yet blocks every spec, until it is retired", () => {
  const copy = join(folder(), "spec-proven-design");
  cpSync(SKILL, copy, { recursive: true });
  const spec = write();
  const run = () =>
    spawnSync(process.execPath, [join(copy, "scripts", "spec-proven.ts"), "check", spec], {
      encoding: "utf8",
    });
  const added = { dir: join(copy, "specs"), rules: [] };
  write({ ...added, front: { id: "SPD-2" } });
  const held = run();
  assert.equal(held.status, 1);
  assert.match(held.stdout, /blocks: SPD-1-21 .*\n.*"spdSpecs":\["SPD-1","SPD-2"\]/);
  write({ ...added, front: { id: "SPD-2", status: "retired", approved_by: "person" } });
  assert.equal(run().status, 0);
});

test("what cannot be read blocks", () => {
  const reads = (parts: Parts, message: string): void => {
    const { code, output } = check(write(parts));
    assert.ok(output.includes(`cannot read: ${message}`), output);
    assert.equal(code, 1);
  };
  const [first = ""] = RULES;
  const long = "x".repeat(2001);
  for (const wrong of ["### ABC-1-01 A name", "### ABC-1.1", "## ABC-1-1: A name"])
    reads({ rules: [`${wrong}\n\nIt MUST run.\n`] }, `"${wrong}" is not a rule heading`);
  reads({ rules: [first.replace("Reason", "Reasons")] }, 'ABC-1-1: "- **Reasons:**');
  reads({ rules: [first.replace("Review", "Reason")] }, 'ABC-1-1 has two "Reason" lines');
  reads({ rules: [first.replace("went", long)] }, "a line of ABC-1-1 is longer than 2000");
  reads({ rules: [`### ${long}\n`] }, "a heading is longer than 2000");
  for (const bug of ["It broke.", ["It broke."], [{ found: "It broke." }]])
    reads({ json: { ...JSON_FILE, bugs: { "ABC-1-1": bug } } }, "a bug of ABC-1-1 is not {");
  reads({ rules: [first + "```json\n"] }, "a code block is not closed");
  reads({ rules: [first + "```json\n{}\n```\n"] }, "ABC-1-1 has two example blocks");
  reads({ rules: [first.replace("{", "")] }, "ABC-1-1's example block is not a JSON object");
  reads({ rules: [first.replace("MUST", `${long} MUST`)] }, "ABC-1-1's text is longer than 2000");
  reads({ front: { depends_on: long } }, "a front matter line is longer than 2000 characters");
  reads({ json: "[]" }, "ABC-1.md's JSON file is not a JSON object");
  reads({ json: { ...JSON_FILE, bugs: [] } }, 'the section "bugs" is not an object');
  const bad = [[], { good: [] }].map((v) => ({ ...JSON_FILE, examples: { "ABC-1-1": v } }));
  for (const json of bad) reads({ json }, "the extra examples of ABC-1-1 are not");
});

test("a rule longer than one line, and a heading inside a code block, are read as text", () => {
  const path = write({
    rules: ["#### ABC-1-1 A name\nIt MUST\nrun.\n```text\n### ABC-1-1\n```\n```json\n{}\n```"],
  });
  const [only, ...rest] = readSpec(path).rules;
  assert.equal(only?.text, "It MUST run.");
  assert.equal(rest.length, 0);
});

test("a body of 100,000 lines is read", () => {
  const path = write({ rules: [...RULES, "text\n".repeat(100_000)] });
  assert.equal(check(path).code, 0);
});

test("the specs a spec depends on are found, checked, and hold up the spec that names them", () => {
  const dir = folder();
  write({ dir, front: { id: "ABC-2", version: "2026.1.5" }, rules: [], name: "ABC-2" });
  const person = { status: "approved", approved_by: "person" };
  const draft = check(write({ dir, front: { ...person, depends_on: "ABC-2@2026.1.5" } }));
  assert.match(draft.output, /blocks: SPD-1-12/);
  assert.match(draft.output, /ABC-2\.md \(draft\): ok/);
  const old = check(write({ dir, front: { depends_on: "ABC-2@2026.1.4, ABC-2" } }));
  assert.match(old.output, /blocks: SPD-1-13/);
  write({ dir, front: { id: "ABC-2", ...person }, rules: [] });
  assert.equal(check(write({ dir, front: { ...person, depends_on: "ABC-2@2026.1.1" } })).code, 0);
  // SPD-1 is found in the skill
  const { version } = readSpec(SPD1_PATH);
  assert.equal(check(write({ dir, front: { depends_on: `SPD-1@${version}` } })).code, 0);
});

test("the same rule written twice is reported and does not block", () => {
  const again = rule("ABC-1-3", "A price MUST be  positive", {}, {});
  const { code, output } = check(write({ rules: [...RULES, again] }));
  assert.equal(code, 0);
  assert.match(output, /the same rule written twice: ABC-1-1, ABC-1-3/);
});

const GIT_ENV = {
  ...process.env,
  GIT_CONFIG_GLOBAL: "/dev/null",
  GIT_CONFIG_NOSYSTEM: "1",
  GIT_AUTHOR_NAME: "test",
  GIT_AUTHOR_EMAIL: "test@example.com",
  GIT_COMMITTER_NAME: "test",
  GIT_COMMITTER_EMAIL: "test@example.com",
};

/** A git repo holding one committed spec. */
function committed(parts: Parts): string {
  const dir = folder();
  const git = (...args: string[]) => execFileSync("git", ["-C", dir, ...args], { env: GIT_ENV });
  git("init", "-q");
  write({ ...parts, dir });
  git("add", ".");
  git("commit", "-q", "--no-gpg-sign", "-m", "spec");
  return dir;
}

test("--since: a number never goes, a change needs a version, a tool approves only versions", () => {
  const approved = { status: "approved", approved_by: "person" };
  const dir = committed({ front: { ...approved, depends_on: "SPD-1@1" } });
  const now = (parts: Parts): string => check(write({ ...parts, dir }), "--since", "HEAD").output;
  const first = { front: { version: "2026.1.2" }, rules: [RULES[0]!] };
  assert.match(now(first), /blocks: SPD-1-8/);
  assert.match(now({ rules: [RULES[0]!] }), /blocks: SPD-1-14/);

  const tool = { status: "approved", approved_by: "tool", version: "2026.1.2" };
  const depends_on = "SPD-1@2";
  assert.doesNotMatch(now({ front: { ...tool, depends_on } }), /SPD-1-(8|14|15) /);
  assert.match(now({ front: { ...tool, depends_on }, rules: [...RULES].reverse() }), /SPD-1-15 /);
  assert.match(now({ front: { ...tool, depends_on: "" } }), /SPD-1-15 /);
});

const RETIRED = { status: "retired", approved_by: "person" };

const PAGE = "https://example.com/limits";
const linking = (text: string): string[] => [...RULES, `\n${text}\n`];
const readOn = (links: unknown) => ({ ...JSON_FILE, links });

test("an outside page a spec links is listed with the day it was read, or it blocks", () => {
  const rules = linking(`The limit is [theirs](${PAGE}#size), or see ${PAGE}.`);
  blocks({ rules }, "SPD-1-34");
  blocks({ rules, json: readOn({ "https://example.com/other": "2026-01-02" }) }, "SPD-1-34");
  // Not a day, a day that never was, and one after the spec's last update
  for (const day of ["", "today", 7, "2025-02-29", "2026-01-03"])
    blocks({ rules, json: readOn({ [PAGE]: day }) }, "SPD-1-34");
  assert.equal(check(write({ rules, json: readOn({ [PAGE]: "2026-01-02" }) })).code, 0);
  assert.equal(check(write({ rules, front: RETIRED })).code, 0);
});

test("every form of a link counts, and an address that is only a value does not", () => {
  const pages = ["a", "b", "c", "d"].map((name) => `https://example.com/${name}`);
  const [a, b, c, d] = pages;
  const forms = `[one](${a} "title"), <${b}>, **${c}**\n\n[four]: ${d}#part`;
  assert.deepEqual(readSpec(write({ rules: linking(forms) })).links, pages);
  const values = `Send it to \`${PAGE}\`.\n\n\`\`\`text\n${PAGE}\n\`\`\``;
  assert.deepEqual(readSpec(write({ rules: linking(values) })).links, []);
});

test("--since: a changed spec has its pages read again, and other versions alone need no reading", () => {
  const rules = linking(`See ${PAGE}.`);
  const json = readOn({ [PAGE]: "2026-01-02" });
  const person = { status: "approved", approved_by: "person" };
  const dir = committed({ rules, json, front: { ...person, depends_on: "SPD-1@1" } });
  const now = (parts: Parts): string =>
    check(write({ rules, json, dir, ...parts }), "--since", "HEAD").output;
  const next = { ...person, version: "2026.2.1", updated_at: "2026-02-03T00:00:00Z" };
  const changed = { front: next, rules: [...rules, "\nMore.\n"] };
  // The day of the last update still counts; a day before it does not
  assert.doesNotMatch(now(changed), /SPD-1-34 /);
  const old = readOn({ [PAGE]: "2026-01-01" });
  assert.match(now({ ...changed, json: old }), /blocks: SPD-1-34 /);
  assert.doesNotMatch(now({ ...changed, json: readOn({ [PAGE]: "2026-02-03" }) }), /SPD-1-34 /);

  const older = committed({ rules, json: old, front: { ...person, depends_on: "SPD-1@1" } });
  const moved = { ...next, approved_by: "tool", depends_on: "SPD-1@2" };
  const { output } = check(
    write({ rules, json: old, front: moved, dir: older }),
    "--since",
    "HEAD",
  );
  assert.doesNotMatch(output, /SPD-1-(15|34) /);
});

test("a person retires a spec; it holds up approved specs that depend on it, and no rule of it repeats", () => {
  blocks({ front: { status: "retired" } }, "SPD-1-19");
  blocks({ front: { ...RETIRED, approved_by: "tool" } }, "SPD-1-19");
  const dir = folder();
  // The version it depends on is out of date, and stays so
  write({ dir, front: { id: "ABC-2", depends_on: "SPD-1@1", ...RETIRED }, rules: [] });
  const depends_on = "ABC-2@2026.1.1";
  const held = check(
    write({ dir, front: { status: "approved", approved_by: "person", depends_on } }),
  );
  assert.equal(held.code, 1);
  assert.match(held.output, /blocks: SPD-1-12/);
  assert.match(held.output, /ABC-2\.md \(retired\): ok/);
  const again = rule("ABC-2-1", "A price MUST be positive.", {}, {});
  write({ dir, front: { id: "ABC-2", ...RETIRED }, rules: [again] });
  const replaced = check(write({ dir, front: { depends_on } }));
  assert.equal(replaced.code, 0);
  assert.doesNotMatch(replaced.output, /written twice/);
});

test("--since: an approved spec is never a draft again, and may be retired", () => {
  const dir = committed({ front: { status: "approved", approved_by: "person" } });
  const now = (front: Partial<typeof FRONT>) => check(write({ front, dir }), "--since", "HEAD");
  assert.match(now({ version: "2026.1.2" }).output, /blocks: SPD-1-32 /);
  const next = { version: "2026.1.2", approved_by: "person" };
  assert.equal(now({ ...next, status: "approved" }).code, 0);
  assert.equal(now({ ...next, status: "retired" }).code, 0);
});

test("--since: a retired spec comes back as a draft with a new version", () => {
  const dir = committed({ front: RETIRED });
  const now = (front: Partial<typeof FRONT>) => check(write({ front, dir }), "--since", "HEAD");
  const version = "2026.1.2";
  assert.equal(now(RETIRED).code, 0);
  assert.equal(now({ version }).code, 0);
  assert.match(now({}).output, /blocks: SPD-1-20/);
  const approved = now({ status: "approved", approved_by: "person", version });
  assert.match(approved.output, /blocks: SPD-1-20/);
});

test("SPD-1-35: a copy of a spec elsewhere in the repo blocks, committed or not", () => {
  const dir = committed({});
  const path = join(dir, "ABC-1.md");
  const copies = /blocks: SPD-1-35 .*\n {6}files with its id: .*"\.\.\/notes\/new\.md"/;
  assert.doesNotMatch(check(path).output, /SPD-1-35/);

  // A page that only names the spec, or shows its front matter lower down, is no copy
  const specs = join(dir, "specs");
  mkdirSync(join(dir, "notes"));
  mkdirSync(specs);
  const moved = write({ dir: specs });
  rmSync(path);
  const text = readFileSync(moved, "utf8");
  writeFileSync(join(dir, "notes/about.md"), `About ABC-1:\n\n${text}`);
  assert.doesNotMatch(check(moved).output, /SPD-1-35/);

  writeFileSync(join(dir, "notes/new.md"), text);
  assert.match(check(moved).output, copies);
  // A spec with no id has no copies to find; SPD-1-2 blocks it
  assert.doesNotMatch(
    check(write({ dir: specs, front: { id: "" }, name: "X" })).output,
    /SPD-1-35/,
  );
  assert.match(check(write()).output, /not checked: .*SPD-1-35/);
});

// ---------------------------------------------------------------- specs beside the code they are about

interface Index {
  specs: { id: string; title: string; file: string; dependsOn: string[]; neededBy: string[] }[];
  below: { id: string; title: string; index: string }[];
}
const indexAt = (...path: string[]): Index =>
  JSON.parse(readFileSync(join(...path, "index.json"), "utf8")) as Index;

test("a spec is found by its id anywhere in the repo, and the index names who needs it", () => {
  const dir = committed({ front: { version: "2026.1.7" } });
  const site = join(dir, "sites", "web", "specs");
  mkdirSync(site, { recursive: true });
  const at = { dir: site, front: { id: "ABC-WEB-1", depends_on: "ABC-1@2026.1.7" } };
  const rules = [rule("ABC-WEB-1-1", "It MUST run.", {}, {})];
  const spec = write({ ...at, rules });
  assert.match(check(spec).output, /blocks: SPD-1-33 /); // ABC-1's index does not name it yet
  assert.equal(runSpec(["index", dir]).code, 0);
  assert.deepEqual(indexAt(dir).specs[0]?.neededBy, ["ABC-WEB-1"]);
  const { code, output } = check(spec);
  assert.equal(code, 0, output);
  assert.match(output, /^ABC-WEB-1\.md \(draft\): ok\n[^]*^ABC-1\.md \(draft\): ok$/m);

  // An SPD spec's index says nothing of the repo it was copied to
  const { version } = readSpec(SPD1_PATH);
  const method = join(dir, "method");
  mkdirSync(method);
  write({ dir: method, front: { id: "SPD-9" }, rules: [] });
  write({ ...at, front: { ...at.front, depends_on: `SPD-9@2026.1.1, SPD-1@${version}` }, rules });
  assert.equal(runSpec(["index", method, "--check"]).code, 0);

  const none = write({ ...at, front: { ...at.front, depends_on: "ABC-7@1, ../ABC@1" }, rules });
  assert.match(check(none).output, /blocks: SPD-1-13 .*\n.*"not found","not found"/);
});

test("each index leads to the indexes directly under it, so every level is reached", () => {
  const dir = committed({});
  const add = (id: string, ...path: string[]) => {
    const at = join(dir, ...path);
    mkdirSync(at, { recursive: true });
    return write({ dir: at, front: { id }, rules: [] });
  };
  const linked = (...path: string[]) => {
    const { specs, below } = indexAt(dir, ...path);
    return [...specs.map((spec) => spec.file), ...below.map((set) => set.index)];
  };
  const deep = add("ABC-WEB-UI-1", "a b", "ui");
  // Nothing is between them yet, so the top lists it; until it does, the new spec blocks
  assert.match(check(deep).output, /blocks: SPD-1-33 /);
  assert.equal(runSpec(["index", dir]).code, 0);
  assert.deepEqual(linked(), ["ABC-1.md", "a b/ui/index.json"]);
  assert.equal(check(deep).code, 0);

  // A level between takes it over, and a prefix that only begins the same is not under it
  const middle = add("ABC-WEB-1", "web");
  add("ABCD-X-1", "other");
  assert.match(check(middle).output, /blocks: SPD-1-33 /);
  assert.equal(runSpec(["index", dir]).code, 0);
  assert.deepEqual(linked(), ["ABC-1.md", "web/index.json"]);
  assert.deepEqual(linked("web"), ["ABC-WEB-1.md", "../a b/ui/index.json"]);
  for (const spec of [deep, middle, join(dir, "ABC-1.md")]) assert.equal(check(spec).code, 0);
  // One beside the spec above it is listed once
  add("ABC-OPS-1", "zone");
  add("ABC-TWO-1");
  const below = ["zone/index.json", "web/index.json"];
  assert.deepEqual(linked(), ["ABC-1.md", "ABC-TWO-1.md", ...below]);
  const [ops] = indexAt(dir).below;
  assert.deepEqual(ops, { id: "ABC-OPS-1", title: "A spec", index: "zone/index.json" });
  // More specs in a set change nothing above; the same set in another folder has a line of its own
  assert.equal(check(add("ABC-WEB-2", "web")).code, 0);
  assert.match(check(add("ABC-WEB-3", "more")).output, /blocks: SPD-1-33 /);
  assert.equal(runSpec(["index", dir]).code, 0);
  assert.deepEqual(linked().slice(2), [...below, "more/index.json"]);
});

test("a prefix has one part or more, each with a letter first", () => {
  for (const id of ["ABC-1", "ABC-WEB-1", "A1-B2-10", "ABC-WEB-UI-1"])
    assert.equal(check(write({ front: { id }, rules: [] })).code, 0);
  for (const id of ["ABC-1-2", "ABC-WEB-1-2", "ABC-2WEB-1", "ABC--1", "ABC-WEB", "ABC-web-1"])
    blocks({ front: { id }, rules: [] }, "SPD-1-2");
});

const byLemma = (lemmas: string) =>
  SAID.replace("**Proof:** the value.", `**Proof, by lemma:** ${lemmas} show it.`);

test("SPD-1-36: a rule proved by lemma names one that is in the repo, and is never called met", () => {
  const dir = committed({});
  const now = (lemmas: string) =>
    check(write({ dir, rules: [rule("ABC-1-1", "It MUST run.", {}, {}, byLemma(lemmas))] }));
  writeFileSync(
    join(dir, "Orders.dfy"),
    "lemma Loose() {}\nmodule {:options} Orders.Late {\n  lemma {:induction n} Held(n: nat) {}\n" +
      "  // lemma Gone()\n}\nmodule Other {\n  twostate lemma Paid'() {}\n}\n",
  );
  const held = now("`Orders.Late.Held` and `Other.Paid'`");
  assert.equal(held.code, 0, held.output);
  assert.match(held.output, /proved at the gate, not here: ABC-1-1$/m);
  assert.doesNotMatch(held.output, /review: ABC-1-1/);
  for (const lemmas of ["`Orders.Late.Gone`", "`Other.Held`", "`Held`", "they"])
    assert.match(now(lemmas).output, /blocks: SPD-1-36 .*\n {6}ABC-1-1: \{"named"/);
  rmSync(join(dir, "Orders.dfy"));
  assert.match(now("`Other.Paid'`").output, /blocks: SPD-1-36 /);
  const outside = write({ rules: [rule("ABC-1-1", "It MUST run.", {}, {}, byLemma("`A.B`"))] });
  assert.match(check(outside).output, /not checked: .*SPD-1-36/);
});

test("--since: a new spec has no earlier copy, and a wrong revision is an error", () => {
  const dir = committed({ json: null });
  const added = write({ dir, front: { id: "ABC-3", approved_by: "tool" } });
  assert.match(
    check(added, "--since", "HEAD").output,
    /not checked: SPD-1-8, SPD-1-14, SPD-1-15, SPD-1-20, SPD-1-32/,
  );
  const missing = check(added, "--since", "nowhere");
  assert.equal(missing.code, 2);
  assert.match(missing.output, /git knows no revision nowhere/);
});

// ---------------------------------------------------------------- generating

const ABC_MODEL = `module ABC_1 {
  predicate R1(cents: int) { cents > 0 }
  lemma R1Steps() ensures R1(1) {}
  predicate R2(name: string) { |name| < 5 }
}
`;

/** What Dafny writes, in outline: a runtime, the system module, one unused and one used. */
const ABC_JS = `const BigNumber = require('bignumber.js');
let _dafny = { Seq: { of: (...items) => items } };
let _System = (function() { return {};
})(); // end of module _System
let Unused = (function() { return {};
})(); // end of module Unused
let Used = (function() { return { limit: 5 };
})(); // end of module Used
let ABC__1 = (function() {
  let $module = {};
  $module.__default = class { static R1(c) { return c.isGreaterThan(0); }
    static R2(n) { return n.length < Used.limit; } };
  return $module;
})(); // end of module ABC__1
`;

/** Runs \`run\` with a \`dafny\` first on PATH that writes \`js\`, or fails when there is none. */
function withDafny<T>(js: string | undefined, run: () => T): T {
  const bin = folder();
  writeFileSync(join(bin, "out.js"), js ?? "");
  const script = js === undefined ? "echo 'parse error'; exit 2" : `cp '${bin}/out.js' "$out.js"`;
  writeFileSync(join(bin, "dafny"), `#!/bin/sh\nfor out; do :; done\n${script}\n`);
  chmodSync(join(bin, "dafny"), 0o755);
  const path = process.env.PATH;
  process.env.PATH = `${bin}${delimiter}${path}`;
  try {
    return run();
  } finally {
    process.env.PATH = path;
  }
}

interface Generated {
  dir: string;
  spec: string;
  args: string[];
}

function setup(model = ABC_MODEL, parts: Parts = {}): Generated {
  const dir = folder();
  const spec = write({ ...parts, dir });
  const at = (file: string): string => join(dir, file);
  writeFileSync(at("Abc1.dfy"), model);
  const args = ["--model", at("Abc1.dfy"), "--examples", at("E.dfy"), "--js", at("abc1.cjs")];
  return { dir, spec, args: ["generate", spec, ...args] };
}

test("generate writes the lemmas and the rules, and --check finds an edited copy", () => {
  const { dir, args } = setup(ABC_MODEL, {
    json: { ...JSON_FILE, examples: { "ABC-1-2": { good: [{ name: 'é"' }], broken: [] } } },
  });
  withDafny(ABC_JS, () => {
    assert.equal(runSpec([...args, "--check"]).code, 1);
    assert.equal(existsSync(join(dir, "abc1.cjs")), false);
    assert.equal(runSpec(args).code, 0);
    assert.deepEqual(runSpec([...args, "--check"]), { code: 0, output: "up to date" });
  });
  const lemmas = readFileSync(join(dir, "E.dfy"), "utf8");
  assert.match(lemmas, /include "Abc1\.dfy"\n\nmodule ABC_1Examples \{\n {2}import M = ABC_1\n/);
  assert.match(lemmas, /R1Good1\(\)\n {4}ensures M\.R1\(cents := 1\)\n {2}\{ M\.R1Steps\(\); \}/);
  assert.match(lemmas, /R2Broken1\(\)\n {4}ensures !M\.R2\(name := "abcdef"\)\n {2}\{\}/);
  assert.ok(lemmas.includes('M.R2(name := "\\u00e9\\u0022")'));
  const js = readFileSync(join(dir, "abc1.cjs"), "utf8");
  assert.doesNotMatch(js, /module Unused/);
  assert.match(js, /module Used/);
  assert.ok(existsSync(join(dir, "bignumber.LICENCE.md")));

  writeFileSync(join(dir, "abc1.cjs"), `${js}// edited\n`);
  const stale = withDafny(ABC_JS, () => runSpec([...args, "--check"]));
  assert.equal(stale.code, 1);
  assert.match(stale.output, /^out of date, generate it again: .*abc1\.cjs$/);
});

test("generate refuses a model that does not match its spec, and says what is missing", () => {
  const refuses = (made: Generated, message: RegExp): void => {
    const { code, output } = withDafny(undefined, () => runSpec(made.args));
    assert.equal(code, 2);
    assert.match(output, message);
  };
  refuses(setup(), /could not translate[^]*parse error/);
  refuses(setup("module M {}"), /ABC-1-1 has no "predicate R1/);
  refuses(setup(ABC_MODEL, { rules: [RULES[0]!] }), /R2 is no rule of ABC-1\.md/);
  refuses(setup("lemma X() {}"), /has no "module <name>" line/);
  refuses(setup(ABC_MODEL.replace("cents: int", "cents: real")), /cents has type real/);
  refuses(setup(ABC_MODEL.replace("cents: int", "price: int")), /keys must be price/);
  refuses(setup(ABC_MODEL.replace("cents: int", "")), /keys must be /);
  refuses(setup(ABC_MODEL, { rules: [rule("ABC-1-1", "It MUST run.", 1, 2)] }), /R2 is no rule/);
  refuses(setup(ABC_MODEL, { json: "" }), /not a JSON object/);
  const case7 = SAID + "\n- **Broken case:** `R7Fails`";
  const named = [rule("ABC-1-1", "It MUST run.", { cents: 1 }, { cents: 0 }, case7), RULES[1]!];
  refuses(setup(ABC_MODEL, { rules: named }), /names the broken case R7Fails, which is no lemma/);
  const unsaid = [RULES[0]!.replace("- **Proof:** the value.\n", ""), RULES[1]!];
  refuses(setup(ABC_MODEL, { rules: unsaid }), /ABC-1-1 has a "predicate R1.*and no Proof line/);
  const may = [rule("ABC-1-1", "It MAY run.", { cents: 1 }, { cents: 0 }), RULES[1]!];
  refuses(setup(ABC_MODEL, { rules: may }), /MAY and has no "lemma R1EveryChoice/);
  const gone = setup();
  rmSync(join(gone.dir, "Abc1.dfy"));
  refuses(gone, /no such file/);
  const none = [rule("ABC-1-1", "It MUST run.", 1, 2), RULES[1]!];
  refuses(setup(ABC_MODEL, { rules: none }), /ABC-1-1: an example's keys must be cents/);
});

test("generate says so when Dafny is not installed", () => {
  const { args } = setup();
  const path = process.env.PATH;
  process.env.PATH = folder();
  try {
    assert.match(runSpec(args).output, /could not translate[^]*ENOENT/);
  } finally {
    process.env.PATH = path;
  }
});

// ---------------------------------------------------------------- facts and coverage

/** A spec with its generated rules, and a facts file. */
function withFacts(facts: unknown, parts: Parts = {}): string[] {
  const { dir, spec, args } = setup(ABC_MODEL, parts);
  assert.equal(withDafny(ABC_JS, () => runSpec(args)).code, 0);
  writeFileSync(join(dir, "facts.json"), JSON.stringify(facts));
  return [spec, "--js", join(dir, "abc1.cjs"), "--facts", join(dir, "facts.json")];
}

const facts = (value: unknown, parts?: Parts) => runSpec(["facts", ...withFacts(value, parts)]);

test("facts: a real system is judged by the spec's own rules, levels and excuses", () => {
  const cheap = { where: "item 7", facts: { cents: 0 } };
  const long = { where: "item 7", facts: { name: "a long name" } };
  const bad = facts({ "ABC-1-1": [cheap], "ABC-1-2": [long] });
  assert.equal(bad.code, 1);
  assert.match(bad.output, /^ABC-1 2026\.1\.1: BLOCKED\n {2}blocks: ABC-1-1 .*\n {6}item 7: /);
  assert.doesNotMatch(bad.output, /ABC-1-2/);

  const excuses = { "ABC-1-1": "Item 7 is a free sample." };
  const excused = facts({ "ABC-1-1": [cheap] }, { json: { ...JSON_FILE, excuses } });
  assert.equal(excused.code, 0);
  assert.match(excused.output, /ok\n {2}excused: ABC-1-1[^]*not checked: ABC-1-2/);
});

const priced = (subject: string, cents: number) => ({ where: "price", subject, facts: { cents } });

test("facts: each subject has a verdict of its own, and an excuse for one leaves the others", () => {
  const given = {
    subjects: ["shop", "help", "lint"],
    "ABC-1-1": [priced("shop", 0), priced("help", 0), { subject: "lint", leftOut: "No prices." }],
    "ABC-1-2": [],
  };
  const excused = (excuses: unknown, value: unknown = given) =>
    facts(value, { json: { ...JSON_FILE, excuses } });
  const one = excused({ "ABC-1-1": { shop: "Samples are free." } });
  assert.equal(one.code, 1);
  assert.match(one.output, /excused: ABC-1-1 A name \[shop\] .*\n {6}excuse: Samples are free\./);
  assert.match(one.output, /blocks: ABC-1-1 A name \[help\] .*\n {6}price: /);
  assert.match(one.output, /not judged by subject: ABC-1-2$/);
  assert.equal(excused({ "ABC-1-1": { shop: "Free.", help: "Free." } }).code, 0);
  const whole = excused(
    { "ABC-1-1": "All of it is free." },
    { ...given, "ABC-1-1": given["ABC-1-1"] },
  );
  assert.equal(whole.output.match(/excused: /g)?.length, 1);

  const paid = { subjects: ["shop"], "ABC-1-1": [priced("shop", 1)] };
  const stale = excused({ "ABC-1-1": { shop: "Free.", gone: "Free." } }, paid);
  assert.equal(stale.code, 0);
  assert.equal(stale.output.match(/stale excuse: ABC-1-1 A name \[(shop|gone)\]/g)?.length, 2);
  // A blank reason, or none at all, excuses nothing
  assert.equal(excused({ "ABC-1-1": { shop: " ", help: "Free." } }).code, 1);
  for (const none of [{ shop: " " }, {}])
    blocks({ json: { ...JSON_FILE, excuses: { "ABC-1-1": none } } }, "SPD-1-16");
});

test("a subject excused under a rule for a person to review is shown", () => {
  const review = SAID.replace("- **Proof:** the value.\n", "");
  const rules = [RULES[0]!, rule("ABC-1-2", "It MUST be kind.", {}, {}, review)];
  const { dir, spec, args } = setup(ABC_MODEL.replace(/ {2}predicate R2.*\n/, ""), {
    rules,
    json: { ...JSON_FILE, excuses: { "ABC-1-2": { shop: "A brand.", help: "" } } },
  });
  assert.equal(withDafny(ABC_JS, () => runSpec(args)).code, 0);
  writeFileSync(join(dir, "facts.json"), "{}");
  const run = ["--js", join(dir, "abc1.cjs"), "--facts", join(dir, "facts.json")];
  const { output } = runSpec(["facts", spec, ...run]);
  assert.match(output, /excused: ABC-1-2 A name \[shop\]/);
  assert.doesNotMatch(output, /\[help\]/);
});

test("SPD-1-37: a subject nobody gathered facts for blocks", () => {
  const missed = { subjects: ["shop", "help"], "ABC-1-1": [priced("shop", 1)] };
  const { code, output } = facts(missed);
  assert.equal(code, 1);
  assert.match(output, /blocks: SPD-1-37 .*\n {6}ABC-1-1: .*"judged":\["shop"\]/);
  // One that is not listed, and one both judged and left out
  assert.equal(facts({ "ABC-1-1": [priced("shop", 1)] }).code, 1);
  const both = [priced("shop", 1), { subject: "shop", leftOut: "Not a shop." }];
  assert.equal(facts({ subjects: ["shop"], "ABC-1-1": both }).code, 1);

  const excuses = { "SPD-1-37": "The help site is not built yet." };
  const json = { ...JSON_FILE, excuses };
  assert.match(facts(missed, { json }).output, /ok\n[^]*excused: SPD-1-37 /);
  assert.match(
    facts({ ...missed, subjects: ["shop"] }, { json }).output,
    /stale excuse: SPD-1-37 /,
  );
  // `check` has no facts, so it cannot say that the excuse is not needed
  assert.match(check(write({ json })).output, /ok\n {2}not checked: .*SPD-1-37/);
});

test("facts: facts the rules cannot read are an error, never a pass", () => {
  const wrong = (value: unknown, message: RegExp): void => {
    const { code, output } = facts(value);
    assert.equal(code, 2);
    assert.match(output, message);
  };
  const one = (given: unknown) => ({ "ABC-1-1": [{ where: "x", facts: given }] });
  wrong([], /must be an object, keyed by rule id/);
  wrong({ "ABC-1-9": [] }, /ABC-1-9 is not a rule of ABC-1/);
  wrong({ "ABC-1-1": {} }, /expected a list of cases/);
  for (const value of [null, { facts: {} }, { where: "x" }])
    wrong({ "ABC-1-1": [value] }, /each case must be/);
  for (const value of [
    { subject: "shop" },
    { subject: "shop", leftOut: " " },
    { subject: " ", where: "x", facts: {} },
    { ...priced("shop", 1), leftOut: "No prices." },
  ])
    wrong({ "ABC-1-1": [value] }, /each case must be/);
  for (const subjects of ["shop", [""], [7]]) wrong({ subjects }, /subjects: expected a list/);
  wrong(one(1), /expected an object/);
  wrong(one({ cents: 1, dollars: 2 }), /has no dollars, only cents/);
  for (const cents of ["1", 1.5, undefined]) wrong(one({ cents }), /cents must be a int/);
  wrong({ "ABC-1-2": [{ where: "x", facts: { name: 1 } }] }, /name must be a string/);
});

test("facts: no system is judged by a retired spec", () => {
  const { code, output } = facts({}, { front: RETIRED });
  assert.equal(code, 2);
  assert.match(output, /ABC-1 is retired/);
});

test("facts: generated rules that disagree with the spec's examples are refused", () => {
  const [spec = "", ...rest] = withFacts({});
  const text = readFileSync(spec, "utf8");
  writeFileSync(spec, text.replace('{"cents":1}', '{"cents":-1}'));
  assert.match(runSpec(["facts", spec, ...rest]).output, /good example 1: .*disagree/);
  writeFileSync(
    spec,
    text + "\n### ABC-1-3\n\nIt MUST run.\n\n- **Proof:** it.\n\n```json\n" + '{"good":{}}\n```\n',
  );
  assert.match(runSpec(["facts", spec, ...rest]).output, /have no rule 3/);
});

test("values of every type an example can hold reach the rules", () => {
  const dir = folder();
  cpSync(join(SKILL, "scripts/bignumber.cjs"), join(dir, "bignumber.cjs"));
  writeFileSync(
    join(dir, "types.cjs"),
    `module.exports = { BigNumber: require("./bignumber.cjs"), dafny: { Seq: { of: (...v) => v } },
  model: { R1: (n, b, s) => b && n.isEqualTo(2) && s[0][0] === "a" },
  rules: { 1: [["n", "nat"], ["b", "bool"], ["s", "seq<seq<string>>"]] } };\n`,
  );
  const rules = new Rules(join(dir, "types.cjs"));
  assert.equal(rules.holds("1", { n: 2, b: true, s: [["a"]] }, "x"), true);
  assert.throws(() => rules.holds("1", { n: -1, b: true, s: [] }, "x"), /n must be a nat/);
  assert.throws(() => rules.holds("1", { n: 1, b: 0, s: [] }, "x"), /b must be a bool/);
  assert.throws(() => rules.holds("1", { n: 1, b: true, s: "a" }, "x"), /s must be a list/);
  assert.equal(isJsonType("seq<seq<int>>"), true);
  assert.equal(isJsonType("seq<real>"), false);
});

test("coverage counts the rules code names and the files that name none", () => {
  const args = withFacts({});
  const code = folder();
  mkdirSync(join(code, "src"));
  mkdirSync(join(code, "node_modules"));
  mkdirSync(join(code, ".git"));
  writeFileSync(
    join(code, "src", "price.ts"),
    "// ABC-1-1: positive\n// not ABC-1-12, nor X-ABC-1-2\n",
  );
  writeFileSync(join(code, "src", "name.ts"), "// ABC-1-21\n");
  writeFileSync(join(code, "z.ts"), "\n");
  const run = (at: string) => runSpec(["coverage", ...args.slice(0, 3), "--code", at]);
  const { code: exit, output } = run(code);
  assert.equal(exit, 0);
  assert.deepEqual(output.split("\n"), [
    "proof coverage: 2 of 2 rules have a proved predicate",
    "spec coverage: 1 of 2 rules are named in code",
    "spec coverage: 1 of 3 files name a rule",
    "  named nowhere: ABC-1-2",
    `  name no rule: ${join(code, "src", "name.ts")}, ${join(code, "z.ts")}`,
  ]);
  assert.match(run(join(code, "gone")).output, /no such folder/);
  writeFileSync(join(code, "src", "price.ts"), "// ABC-1-1, ABC-1-2\n");
  assert.equal(run(join(code, "src", "..", "src")).output.includes("named nowhere"), false);
  rmSync(join(code, "src", "name.ts"));
  assert.equal(run(join(code, "src")).output.includes("name no rule"), false);
});

// ---------------------------------------------------------------- the index

test("index: every spec of a folder is listed, and an index left behind blocks", () => {
  const dir = folder();
  const path = join(dir, "index.json");
  write({ dir, front: { id: "ABC-10" }, rules: [] });
  write({ dir, front: { id: "ABC-2", depends_on: "ABC-10@2026.1.1" }, rules: [] });
  writeFileSync(join(dir, "NOTES.md"), "Not a spec.\n");
  const both = { title: "A spec", status: "draft", version: "2026.1.1" };
  const wanted = {
    specs: [
      { id: "ABC-2", file: "ABC-2.md", ...both, dependsOn: ["ABC-10"], neededBy: [] },
      { id: "ABC-10", file: "ABC-10.md", ...both, dependsOn: [], neededBy: ["ABC-2"] },
    ],
    below: [],
  };
  assert.deepEqual(indexAt(dir), wanted);

  // A formatter may lay it out again: only what it holds counts
  const text = readFileSync(path, "utf8");
  writeFileSync(path, JSON.stringify(JSON.parse(text)));
  assert.deepEqual(runSpec(["index", dir]), { code: 0, output: "up to date" });

  writeFileSync(path, text.replace("draft", "approved"));
  assert.match(check(join(dir, "ABC-2.md")).output, /blocks: SPD-1-33 .*\n {6}index\.json, which/);
  const stale = runSpec(["index", dir, "--check"]);
  assert.equal(stale.code, 1);
  assert.match(stale.output, /^out of date, generate it again: .*index\.json$/);
  assert.equal(runSpec(["index", dir]).code, 0);
  assert.equal(readFileSync(path, "utf8"), text);
});

test("index: YAML is the project's choice, holds the same, and is kept to", () => {
  const dir = committed({});
  const web = join(dir, "web");
  mkdirSync(web);
  const spec = write({
    dir: web,
    front: { id: "ABC-WEB-1", depends_on: "ABC-1@2026.1.1" },
    rules: [],
  });
  const says = (args: string[], message: RegExp): void => {
    const { code, output } = runSpec(["index", ...args]);
    assert.equal(code, 2);
    assert.match(output, message);
  };
  says([dir, "--format", "yaml"], /has index\.json: remove it to use index\.yaml/);
  says([dir, "--format", "toml"], /--format is json or yaml, not toml/);
  for (const at of [web, dir]) rmSync(join(at, "index.json"));
  assert.equal(runSpec(["index", web, "--format", "yaml"]).code, 0);
  assert.equal(runSpec(["index", dir, "--format", "yaml"]).code, 0);
  const path = join(dir, "index.yaml");
  const text = readFileSync(path, "utf8");
  assert.equal(
    text,
    `# Generated by spec-proven index; do not edit or format.
specs:
  - id: "ABC-1"
    title: "A spec"
    file: "ABC-1.md"
    status: "draft"
    version: "2026.1.1"
    dependsOn: []
    neededBy: ["ABC-WEB-1"]
below:
  - id: "ABC-WEB-1"
    title: "A spec"
    index: "web/index.yaml"
`,
  );
  assert.match(readFileSync(join(web, "index.yaml"), "utf8"), /\nbelow: \[\]\n$/);
  assert.deepEqual(runSpec(["index", dir]), { code: 0, output: "up to date" });
  assert.equal(check(spec).code, 0);

  writeFileSync(path, text.replace("draft", "approved"));
  assert.match(check(spec).output, /blocks: SPD-1-33 .*\n {6}index\.yaml, which/);
  assert.equal(runSpec(["index", dir]).code, 0);
  assert.equal(readFileSync(path, "utf8"), text);
  writeFileSync(path, "ours: true\n");
  says([dir], /is not an index of specs/);
  writeFileSync(join(dir, "index.json"), "{}");
  says([dir], /has two indexes, index\.json and index\.yaml: remove one/);
});

test("index: a title is given without the spec's id, and is empty when there is none", () => {
  const dir = folder();
  const path = write({ dir });
  const text = readFileSync(path, "utf8");
  for (const [heading, title] of [
    ["# ABC-1: A | B", "A | B"],
    ["", ""],
  ] as const) {
    writeFileSync(path, text.replace("# A spec", heading));
    assert.equal(runSpec(["index", dir]).code, 0);
    assert.equal(indexAt(dir).specs[0]?.title, title);
  }
});

test("index: a file that is no index of specs is not written over", () => {
  const dir = folder();
  const spec = write({ dir });
  for (const other of ["not JSON", "[]", '{ "specs": [] }']) {
    writeFileSync(join(dir, "index.json"), other);
    assert.match(check(spec).output, /blocks: SPD-1-33 /);
    const { code, output } = runSpec(["index", dir]);
    assert.equal(code, 2);
    assert.match(output, /is not an index of specs/);
    assert.equal(readFileSync(join(dir, "index.json"), "utf8"), other);
  }
  assert.match(runSpec(["index", join(dir, "gone")]).output, /no such folder/);
});

// ---------------------------------------------------------------- the command line

test("bad arguments print the usage or the reason, with exit code 2", () => {
  for (const args of [[], ["fly", "x"], ["toString", "x"], ["check"]])
    assert.match(runSpec(args).output, /^usage:/);
  const path = write();
  const says = (args: string[], message: RegExp): void => {
    const { code, output } = runSpec(args);
    assert.equal(code, 2);
    assert.match(output, message);
  };
  says(["check", "--fly", path], /--fly/);
  says(["check", join(root, "none.md")], /no such file/);
  says(["facts", path], /--js is missing/);
  says(["facts", path, "--js", join(root, "none.cjs")], /run "spec-proven\.ts generate"/);
  says(["facts", path, "--js", SPD1_JS, "--facts", join(root, "none")], /missing or is not JSON/);
});

test("a fault in the checker itself is not hidden", () => {
  const broken = join(folder(), "broken.cjs");
  writeFileSync(broken, "throw new TypeError('broken');\n");
  assert.throws(() => runSpec(["facts", write(), "--js", broken, "--facts", broken]), TypeError);
});

test("the scripts run from a copy of the skill's folder alone", () => {
  const copy = join(folder(), "spec-proven-design");
  cpSync(SKILL, copy, { recursive: true });
  const run = (...args: string[]) =>
    spawnSync(process.execPath, [join(copy, "scripts", "spec-proven.ts"), ...args], {
      encoding: "utf8",
    });
  const ok = run("check", join(copy, "specs", "SPD-1.md"));
  assert.equal(ok.status, 0, ok.stderr);
  assert.match(ok.stdout, /^SPD-1\.md \(approved\): ok\n/);
  assert.equal(run("check", write({ front: { version: "" } })).status, 1);
  assert.equal(run().status, 2);
});
