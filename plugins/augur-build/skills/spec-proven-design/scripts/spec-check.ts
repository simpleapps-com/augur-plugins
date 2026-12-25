// Checks a spec against SPD-1, or a real system's facts against its own spec. This file gathers
// facts and prints; whether a rule holds and what that means are the generated model's answers.
import { execFileSync } from "node:child_process";
import { existsSync, readFileSync } from "node:fs";
import { basename, dirname, join } from "node:path";

import {
  findSpec,
  isProved,
  jsonPath,
  levelOf,
  parseSpec,
  readSpec,
  type Rule,
  SPD1_PATH,
  spd1,
  type Spec,
} from "./spec-file.ts";
import { currentIndex, specsIn, writtenIndex } from "./spec-index.ts";
import { type Facts, isRecord, type Rules, UserError } from "./spec-rules.ts";

/** One thing checked against a rule: where it was found, and its facts. */
interface Case {
  where: string;
  facts: unknown;
}

export interface Report {
  blocked: boolean;
  lines: string[];
}

interface Judged {
  rules: Rules;
  /** The spec whose rules are applied. */
  of: Spec;
  excuses: Record<string, string>;
  /** The cases of each rule number; a rule with no entry was not checked. */
  cases: Map<string, Case[]>;
  verbose: boolean;
}

const excuseCounts = (excuses: Record<string, string>, id: string): boolean =>
  id in excuses && spd1.call("ExcuseCounts", id, excuses[id]) === true;

/** The rules that no proof answers for: a person checks them, or the proof is still to be written. */
function leftToPeople(rules: Rule[]): string[] {
  const without = rules.filter((r) => !r.retired && !isProved(r));
  const ids = (some: Rule[]): string => some.map((r) => r.id).join(", ");
  const planned = without.filter((r) => r.parts.planned !== "");
  const review = without.filter((r) => r.parts.planned === "");
  return [
    ...(planned.length > 0 ? [`  proof not built yet: ${ids(planned)}`] : []),
    ...(review.length > 0 ? [`  for a person to review: ${ids(review)}`] : []),
  ];
}

/** One verdict for each rule: it holds when it holds in every case. */
function judge({ rules, of, excuses, cases, verbose }: Judged): Report {
  const report: Report = { blocked: false, lines: [] };
  const unchecked: string[] = [];
  for (const rule of of.rules.filter((r) => !r.retired)) {
    const excused = excuseCounts(excuses, rule.id);
    const reason = String(excuses[rule.id]);
    const found = cases.get(rule.number);
    // An excuse for a rule no proof answers for says that a person found it not met
    if (!found && !isProved(rule)) {
      if (excused) addVerdict(report, rule, { met: false, failed: [], excused, reason, verbose });
      continue;
    }
    if (!found) {
      unchecked.push(rule.id);
      continue;
    }
    const failed = found.filter(
      (c) => !rules.holds(rule.number, c.facts, `${rule.id}, ${c.where}`),
    );
    addVerdict(report, rule, { met: failed.length === 0, failed, excused, reason, verbose });
  }
  if (unchecked.length > 0) report.lines.push(`  not checked: ${unchecked.join(", ")}`);
  report.lines.push(...leftToPeople(of.rules));
  return report;
}

interface Outcome {
  met: boolean;
  failed: Case[];
  excused: boolean;
  reason: string;
  verbose: boolean;
}

function addVerdict(report: Report, rule: Rule, outcome: Outcome): void {
  const { met, failed, excused, reason, verbose } = outcome;
  const level = levelOf(rule);
  const verdict = String(spd1.call("VerdictFor", level, met, excused));
  if (verdict === "blocks") report.blocked = true;
  if (!spd1.call("ShownFor", level, met, excused, verbose)) return;
  report.lines.push(`  ${verdict}: ${rule.id} ${rule.name} (${level}): ${rule.text}`);
  if (excused) report.lines.push(`      excuse: ${reason}`);
  for (const c of failed) report.lines.push(`      ${c.where}: ${JSON.stringify(c.facts)}`);
}

// ---------------------------------------------------------------- a spec against SPD-1

const one = (where: string, facts: Facts): Case[] => [{ where, facts }];

/** SPD-1-34's facts; `changedSince` is when the copy it was changed from was updated, if any. */
const pagesRead = (spec: Spec, changedSince: string): [string, Case[]] => [
  "34",
  one(`the links, and "links" in ${basename(jsonPath(spec.path))}`, {
    status: spec.status,
    links: spec.links,
    listed: Object.keys(spec.readOn),
    readOn: Object.values(spec.readOn),
    updatedAt: spec.updatedAt,
    changedSince,
  }),
];

/** The facts that need no other file. */
function ownCases(spec: Spec): [string, Case[]][] {
  const { fileName, version, status } = spec;
  const perRule = (rules: Rule[], facts: (rule: Rule) => Facts): Case[] =>
    rules.map((rule) => ({ where: rule.id, facts: facts(rule) }));
  const counts = (r: Rule): Facts => ({ good: r.good.length, broken: r.broken.length });
  const used = spec.rules.filter((r) => !r.retired);
  const checkedBy = ({ parts: { proof, planned, review } }: Rule): Facts => ({
    proof,
    planned,
    review,
  });
  return [
    ["1", one(fileName, { fileName, frontMatter: spec.hasFront })],
    ["2", one(fileName, { id: spec.id, fileName })],
    ["3", one("version", { version })],
    ["4", one("version", { version })],
    ["5", one("updated_at", { updatedAt: spec.updatedAt })],
    ["6", one("status", { status })],
    ["7", one("rule headings", { numbers: spec.rules.map((r) => Number(r.number)) })],
    ["9", perRule(spec.rules, (r) => ({ text: r.text }))],
    ["10", perRule(used, counts)],
    ["16", one("excuses", { reasons: Object.values(spec.excuses) })],
    ["17", perRule(spec.rules, (r) => ({ retired: r.retired, ...counts(r) }))],
    ["19", one("approved_by", { status, approvedBy: spec.approvedBy })],
    ["22", one("excuses", { excused: Object.keys(spec.excuses) })],
    ["23", perRule(used, (r) => ({ name: r.name }))],
    ["24", perRule(used, (r) => ({ reason: r.parts.reason }))],
    ["25", perRule(used, (r) => ({ appliesTo: r.parts.appliesTo }))],
    ["27", perRule(used, checkedBy)],
    ["28", perRule(used, checkedBy)],
    [
      "31",
      spec.bugs.map(({ id, found, settled }) => ({
        where: `${id}: ${found}`,
        facts: { settled, excused: excuseCounts(spec.excuses, id) },
      })),
    ],
    pagesRead(spec, ""),
  ];
}

const ruleIds = (spec: Spec): string[] => spec.rules.map((r) => r.id);

/** The facts that need the specs beside it, or that it depends on. */
function folderCases(spec: Spec): [string, Case[]][] {
  const folder = dirname(spec.path);
  const found = spec.dependsOn.map((d) => findSpec(folder, d.id));
  const reached = withDependencies([spec.path]);
  const written = `README.md, which "spec-proven.ts index ${folder}" writes`;
  const known = [spec, readSpec(SPD1_PATH), ...found.filter((s) => s !== undefined)];
  return [
    [
      "11",
      one(basename(jsonPath(spec.path)), {
        sections: spec.sections,
        listed: spec.listed,
        known: known.flatMap(ruleIds),
      }),
    ],
    [
      "12",
      one("depends_on", {
        status: spec.status,
        dependencies: found.map((s) => s?.status ?? "not found"),
      }),
    ],
    [
      "13",
      one("depends_on", {
        status: spec.status,
        named: spec.dependsOn.map((d) => d.version),
        current: found.map((s) => s?.version ?? "not found"),
      }),
    ],
    [
      "30",
      one("depends_on", {
        ids: reached.map((s) => s.id),
        dependsOn: reached.map((s) => (inForce(s) ? s.dependsOn.map((d) => d.id) : [])),
      }),
    ],
    ["33", one(written, { index: writtenIndex(folder), current: currentIndex(folder) })],
  ];
}

const same = (a: unknown, b: unknown): boolean => JSON.stringify(a) === JSON.stringify(b);

/** The facts that need an earlier copy. */
function earlierCases(spec: Spec, before: Spec | undefined): [string, Case[]][] {
  const approval = (onlyVersionsChanged: unknown): [string, Case[]] => [
    "15",
    one("approved_by", { status: spec.status, approvedBy: spec.approvedBy, onlyVersionsChanged }),
  ];
  // Without an earlier copy a tool's approval cannot be checked, so the rule is left unchecked
  if (!before) return spec.approvedBy === "tool" ? [] : [approval(false)];
  const numbers = (rules: Rule[]): number[] => rules.map((r) => Number(r.number));
  const retired = (s: Spec): number[] => numbers(s.rules.filter((r) => r.retired));
  const sameText = spec.body === before.body;
  const sameJson = spec.json === before.json;
  const ids = (s: Spec): string[] => s.dependsOn.map((d) => d.id);
  const sameIds = same(ids(spec), ids(before));
  return [
    [
      "8",
      one("rule headings", {
        before: numbers(before.rules),
        retiredBefore: retired(before),
        now: numbers(spec.rules),
        retiredNow: retired(spec),
      }),
    ],
    [
      "14",
      one("version", {
        changed: spd1.call("Changed", sameText, sameJson, same(spec.dependsOn, before.dependsOn)),
        before: before.version,
        now: spec.version,
      }),
    ],
    approval(spd1.call("OnlyVersionsChanged", before.status, sameText, sameJson, sameIds)),
    [
      "20",
      one("status", {
        statusBefore: before.status,
        before: before.version,
        status: spec.status,
        now: spec.version,
      }),
    ],
    ["32", one("status", { statusBefore: before.status, status: spec.status })],
    // Another version of a spec it depends on is no change to what it says of a page
    pagesRead(spec, spd1.call("Changed", sameText, sameJson, true) ? before.updatedAt : ""),
  ];
}

const GIT_LIMIT_MS = 30_000;

function git(folder: string, args: string[]): string | undefined {
  try {
    return execFileSync("git", ["-C", folder, ...args], {
      encoding: "utf8",
      stdio: ["ignore", "pipe", "ignore"],
      timeout: GIT_LIMIT_MS,
    });
  } catch {
    return undefined;
  }
}

/** SPD-1-35's facts: the repo's Markdown files, committed or not, that have the spec's id. */
function copyCases(spec: Spec): [string, Case[]][] {
  const folder = dirname(spec.path);
  const every = ["ls-files", "-z", "--cached", "--others", "--exclude-standard", "--", ":/*.md"];
  const listed = git(folder, every);
  // Outside a git repo there is no list of files, so the rule is left unchecked
  if (listed === undefined) return [];
  const hasId = (file: string): boolean => {
    const path = join(folder, file);
    if (spec.id === "" || !existsSync(path)) return false;
    const text = readFileSync(path, "utf8");
    return text.includes(spec.id) && parseSpec(path, text, undefined).id === spec.id;
  };
  const sameId = listed.split("\0").filter((file) => file !== "" && hasId(file));
  return [["35", one("files with its id", { file: spec.fileName, sameId })]];
}

/** The spec as it was at a git revision; undefined when it was not there yet. */
function earlierCopy(spec: Spec, since: string): Spec | undefined {
  const folder = dirname(spec.path);
  if (git(folder, ["rev-parse", "--verify", "--quiet", "--end-of-options", since]) === undefined)
    throw new UserError(`git knows no revision ${since} in ${folder}`);
  const at = (file: string): string | undefined => git(folder, ["show", `${since}:./${file}`]);
  const text = at(spec.fileName);
  if (text === undefined) return undefined;
  return parseSpec(spec.path, text, at(basename(jsonPath(spec.path))));
}

/** The specs named, and every spec they depend on, each once. */
function withDependencies(paths: string[]): Spec[] {
  const specs = new Map<string, Spec>();
  const queue = paths.map(readSpec);
  for (const spec of queue) {
    if (specs.has(spec.fileName)) continue;
    specs.set(spec.fileName, spec);
    for (const { id } of spec.dependsOn) {
      const other = findSpec(dirname(spec.path), id);
      if (other) queue.push(other);
    }
  }
  return [...specs.values()];
}

const inForce = (spec: Spec): boolean => spd1.call("InForce", spec.status) === true;

/** Rules with the same words, in one spec or two. Reported, never blocking. */
function repeatedRules(specs: Spec[]): string[] {
  const rules = specs
    .filter(inForce)
    .flatMap((s) => s.rules)
    .filter((r) => !r.retired);
  return rules.flatMap((a, i) =>
    rules
      .slice(i + 1)
      .filter((b) => spd1.call("SameRule", a.text, b.text))
      .map((b) => `the same rule written twice: ${a.id}, ${b.id}`),
  );
}

/** The SPD specs shipped beside SPD-1. One added there blocks every spec until `check` applies it. */
function spdSpecs(): string[] {
  return specsIn(dirname(SPD1_PATH))
    .filter((spec) => spec.id.startsWith("SPD-") && inForce(spec))
    .map((spec) => spec.id);
}

/** `check`: each spec, and the specs it depends on, against SPD-1. */
export function checkSpecs(
  paths: string[],
  options: { verbose: boolean; since: string | undefined },
): Report {
  const of = readSpec(SPD1_PATH);
  const specs = withDependencies(paths);
  const total: Report = { blocked: false, lines: [] };
  const defaults = one("SPD specs", { spdSpecs: spdSpecs(), heldTo: [of.id] });
  for (const spec of specs) {
    const before = options.since === undefined ? undefined : earlierCopy(spec, options.since);
    // SPD-1-18 is about a checker, not a spec: its examples test this one
    const cases = new Map([
      ...ownCases(spec),
      ...folderCases(spec),
      ...copyCases(spec),
      ...earlierCases(spec, before),
      ["18", exampleCases(of, "18")] as const,
      ["21", defaults] as const,
    ]);
    const { verbose } = options;
    const report = judge({ rules: spd1, of, excuses: spec.excuses, cases, verbose });
    const blocked = report.blocked || spec.problems.length > 0;
    total.blocked ||= blocked;
    total.lines.push(
      `${spec.fileName} (${spec.status || "no status"}): ${blocked ? "BLOCKED" : "ok"}`,
      ...spec.problems.map((p) => `  cannot read: ${p}`),
      ...report.lines,
    );
  }
  total.lines.push(...repeatedRules(specs));
  return total;
}

function exampleCases(spec: Spec, number: string): Case[] {
  return spec.rules
    .filter((r) => r.number === number)
    .flatMap((r) => r.good.map((facts, i) => ({ where: `good example ${i + 1}`, facts })));
}

// ---------------------------------------------------------------- a system against its spec

/** The generated rules MUST answer every proved rule's examples as the spec says. */
export function checkExamples(spec: Spec, rules: Rules): void {
  for (const rule of spec.rules.filter((r) => !r.retired && isProved(r))) {
    const sides = [
      ["good", rule.good, true],
      ["broken", rule.broken, false],
    ] as const;
    for (const [side, examples, expected] of sides) {
      for (const [i, example] of examples.entries()) {
        const where = `${rule.id}, ${side} example ${i + 1}`;
        if (rules.holds(rule.number, example, where) !== expected)
          throw new UserError(`${where}: the generated rules disagree; generate them again`);
      }
    }
  }
}

function caseOf(value: unknown, id: string): Case {
  if (!isRecord(value) || typeof value.where !== "string" || !("facts" in value))
    throw new UserError(`${id}: each case must be { "where": "...", "facts": { ... } }`);
  return { where: value.where, facts: value.facts };
}

/** `facts`: what was read from the real system, against the spec's generated rules. */
export function checkFacts(spec: Spec, rules: Rules, facts: unknown, verbose: boolean): Report {
  if (!inForce(spec))
    throw new UserError(`${spec.id} is retired: no system is judged by its rules`);
  checkExamples(spec, rules);
  if (!isRecord(facts)) throw new UserError("the facts must be an object, keyed by rule id");
  const cases = new Map<string, Case[]>();
  for (const [id, list] of Object.entries(facts)) {
    const rule = spec.rules.find((r) => r.id === id && !r.retired);
    if (!rule) throw new UserError(`${id} is not a rule of ${spec.id}`);
    if (!Array.isArray(list)) throw new UserError(`${id}: expected a list of cases`);
    cases.set(
      rule.number,
      list.map((v) => caseOf(v, id)),
    );
  }
  const report = judge({ rules, of: spec, excuses: spec.excuses, cases, verbose });
  report.lines.unshift(`${spec.id} ${spec.version}: ${report.blocked ? "BLOCKED" : "ok"}`);
  return report;
}

// ---------------------------------------------------------------- coverage

/** `coverage`: the rules proved, the rules code names, and the files that name none. Counts only. */
export function coverage(
  spec: Spec,
  rules: Rules,
  files: { path: string; text: string }[],
): Report {
  const active = spec.rules.filter((r) => !r.retired);
  const proved = active.filter((r) => rules.numbers().includes(r.number));
  const named = new Set<string>();
  const silent: string[] = [];
  for (const { path, text } of files) {
    const lines = text.split("\n").filter((line) => line.includes(`${spec.id}-`));
    const cited = active.filter((r) => lines.some((line) => spd1.call("CitesRule", line, r.id)));
    for (const rule of cited) named.add(rule.id);
    if (cited.length === 0) silent.push(path);
  }
  const unnamed = active.filter((r) => !named.has(r.id)).map((r) => r.id);
  const lines = [
    `proof coverage: ${proved.length} of ${active.length} rules have a proved predicate`,
    `spec coverage: ${active.length - unnamed.length} of ${active.length} rules are named in code`,
    `spec coverage: ${files.length - silent.length} of ${files.length} files name a rule`,
  ];
  lines.push(...leftToPeople(active));
  if (unnamed.length > 0) lines.push(`  named nowhere: ${unnamed.join(", ")}`);
  if (silent.length > 0) lines.push(`  name no rule: ${silent.join(", ")}`);
  return { blocked: false, lines };
}
