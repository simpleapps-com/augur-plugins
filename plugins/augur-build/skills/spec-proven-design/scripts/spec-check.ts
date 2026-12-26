// Checks a spec against SPD-1, or a real system's facts against its own spec. This file gathers
// facts and prints; whether a rule holds and what that means are the generated model's answers.
import { readFileSync } from "node:fs";
import { basename, dirname, join } from "node:path";

import {
  type Excuse,
  findSpec,
  isProved,
  jsonPath,
  lemmasNamed,
  levelOf,
  parseSpec,
  readSpec,
  type Rule,
  SPD1_PATH,
  spd1,
  type Spec,
} from "./spec-file.ts";
import { git, repoFiles } from "./spec-git.ts";
import { currentIndex, foldersListing, indexFile, specsIn, writtenIndex } from "./spec-index.ts";
import { type Facts, isRecord, type Rules, UserError } from "./spec-rules.ts";

/** One thing checked against a rule: where it was found, whose it is ("" for no one's), its facts. */
interface Case {
  where: string;
  subject?: string;
  facts: unknown;
}

export interface Report {
  blocked: boolean;
  lines: string[];
}

type Excuses = Record<string, Excuse>;

interface Judged {
  rules: Rules;
  /** The spec whose rules are applied. */
  of: Spec;
  excuses: Excuses;
  /** The cases of each rule number; a rule with no entry was not checked. */
  cases: Map<string, Case[]>;
  verbose: boolean;
}

/** Every reason given for a rule: one, or one for each subject. */
const reasonsFor = (excuse: Excuse): string[] =>
  typeof excuse === "string" ? [excuse] : Object.values(excuse);

const counts = (id: string, reason: string | undefined): boolean =>
  reason !== undefined && spd1.call("ExcuseCounts", id, reason) === true;

/** Whether the rule has an excuse that counts, for all of it or for a subject. */
const excuseCounts = (excuses: Excuses, id: string): boolean =>
  id in excuses && reasonsFor(excuses[id]!).some((reason) => counts(id, reason));

const idsOf = (rules: Rule[]): string => rules.map((r) => r.id).join(", ");

/** The rules proved by a lemma. The prover is not run here, so they are listed and never passed. */
function provedAtGate(rules: Rule[]): string[] {
  const some = rules.filter((r) => !r.retired && r.parts.byLemma !== "");
  return some.length > 0 ? [`  proved at the gate, not here: ${idsOf(some)}`] : [];
}

/** The rules that no proof answers for: it is still to be written, or SPD-1-27 is not met. */
function leftToPeople(rules: Rule[]): string[] {
  const without = rules.filter((r) => !r.retired && !isProved(r));
  const planned = without.filter((r) => r.parts.planned !== "");
  const review = without.filter((r) => r.parts.planned === "" && r.parts.byLemma === "");
  return [
    ...provedAtGate(rules),
    ...(planned.length > 0 ? [`  proof not built yet: ${idsOf(planned)}`] : []),
    ...(review.length > 0 ? [`  for a person to review: ${idsOf(review)}`] : []),
  ];
}

/** Who gets a verdict: each subject of the cases and of the excuse. "" is no subject in particular. */
function subjectsOf(found: Case[], excuse: Excuse | undefined): string[] {
  // One excuse for all of the rule: one verdict for all of it
  if (typeof excuse === "string") return [""];
  const named = found.map((c) => c.subject ?? "");
  const excused = typeof excuse === "object" ? Object.keys(excuse) : [];
  return [...new Set([...(named.length > 0 ? named : [""]), ...excused])];
}

/** One verdict for each rule, or for each subject: it holds when it holds in every case. */
function verdictsOf(
  { rules, excuses }: Pick<Judged, "rules" | "excuses">,
  rule: Rule,
  found: Case[],
): Outcome[] {
  const excuse = excuses[rule.id];
  const wrong = found.filter((c) => !rules.holds(rule.number, c.facts, `${rule.id}, ${c.where}`));
  return subjectsOf(found, excuse).map((subject) => {
    const whole = typeof excuse === "string";
    const failed = wrong.filter((c) => whole || (c.subject ?? "") === subject);
    const reason = typeof excuse === "object" ? excuse[subject] : excuse;
    return { subject, failed, met: failed.length === 0, reason };
  });
}

/** An excuse for a rule no proof here answers for says that a person found it not met. */
function foundByAPerson(rule: Rule, excuse: Excuse = {}): Outcome[] {
  const reasons = typeof excuse === "string" ? { "": excuse } : excuse;
  return Object.entries(reasons)
    .filter(([, reason]) => counts(rule.id, reason))
    .map(([subject, reason]) => ({ subject, failed: [], met: false, reason }));
}

function judge(judged: Judged): Report {
  const { of, excuses, cases, verbose } = judged;
  const report: Report = { blocked: false, lines: [] };
  const unchecked: string[] = [];
  for (const rule of of.rules.filter((r) => !r.retired)) {
    const found = cases.get(rule.number);
    if (!found && isProved(rule)) unchecked.push(rule.id);
    else {
      const outcomes = found
        ? verdictsOf(judged, rule, found)
        : foundByAPerson(rule, excuses[rule.id]);
      for (const outcome of outcomes) addVerdict(report, rule, outcome, verbose);
    }
  }
  if (unchecked.length > 0) report.lines.push(`  not checked: ${unchecked.join(", ")}`);
  report.lines.push(...leftToPeople(of.rules));
  return report;
}

interface Outcome {
  /** Whose verdict it is; "" when the rule is not judged by subject. */
  subject: string;
  met: boolean;
  failed: Case[];
  /** The excuse written for it, if any; whether it counts is the model's to say. */
  reason: string | undefined;
}

function addVerdict(report: Report, rule: Rule, outcome: Outcome, verbose: boolean): void {
  const { subject, met, failed, reason } = outcome;
  const excused = counts(rule.id, reason);
  const level = levelOf(rule);
  const verdict = String(spd1.call("VerdictFor", level, met, excused));
  if (verdict === "blocks") report.blocked = true;
  if (!spd1.call("ShownFor", level, met, excused, verbose)) return;
  const whose = subject === "" ? "" : ` [${subject}]`;
  report.lines.push(`  ${verdict}: ${rule.id} ${rule.name}${whose} (${level}): ${rule.text}`);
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
  const examples = (r: Rule): Facts => ({ good: r.good.length, broken: r.broken.length });
  const used = spec.rules.filter((r) => !r.retired);
  const checkedBy = ({ parts: { proof, byLemma, planned, review } }: Rule): Facts => ({
    proof: proof + byLemma,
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
    ["10", perRule(used, examples)],
    ["16", one("excuses", { reasons: Object.values(spec.excuses).flatMap(reasonsFor) })],
    ["17", perRule(spec.rules, (r) => ({ retired: r.retired, ...examples(r) }))],
    ["19", one("approved_by", { status, approvedBy: spec.approvedBy })],
    ["22", one("excuses", { excused: Object.keys(spec.excuses) })],
    ["23", perRule(used, (r) => ({ name: r.name }))],
    ["24", perRule(used, (r) => ({ reason: r.parts.reason }))],
    ["25", perRule(used, (r) => ({ appliesTo: r.parts.appliesTo }))],
    [
      "27",
      used.map((r) => {
        const { proof, planned } = checkedBy(r);
        return { where: r.id, subject: r.id, facts: { status, proof, planned } };
      }),
    ],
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

/** The specs of the rules that a spec's own rules cite, where a citation is a dependency. */
function citedSpecs(spec: Spec): string[] {
  if (!inForce(spec)) return [];
  const text = spec.rules
    .filter((r) => !r.retired)
    .flatMap(({ text, parts }) => [text, parts.appliesTo, parts.proof, parts.byLemma])
    .join("\n");
  const cited = [...text.matchAll(/([\w-]+)-\d+(?![\w-])/g)].map((match) => String(match[1]));
  return unique(cited).filter((id) => id !== spec.id && spd1.call("IsSpecId", id) === true);
}

const ruleIds = (spec: Spec): string[] => spec.rules.map((r) => r.id);

/** The facts that need other specs: its folder's, or those it depends on. */
function folderCases(spec: Spec): [string, Case[]][] {
  const folder = dirname(spec.path);
  const found = spec.dependsOn.map((d) => findSpec(folder, d.id));
  const reached = withDependencies([spec.path]);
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
      "29",
      one("depends_on", { cited: citedSpecs(spec), dependsOn: spec.dependsOn.map((d) => d.id) }),
    ],
    [
      "30",
      one("depends_on", {
        ids: reached.map((s) => s.id),
        dependsOn: reached.map((s) => (inForce(s) ? s.dependsOn.map((d) => d.id) : [])),
      }),
    ],
    [
      "33",
      foldersListing(spec).map((at) => ({
        where: `${indexFile(at)}, which "spec-proven.ts index ${at}" writes`,
        facts: { index: writtenIndex(at), current: currentIndex(at) },
      })),
    ],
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

/** SPD-1-35's facts: the repo's Markdown files, committed or not, that have the spec's id. */
function copyCases(spec: Spec): [string, Case[]][] {
  const folder = dirname(spec.path);
  const listed = repoFiles(folder, ".md");
  // Outside a git repo there is no list of files, so the rule is left unchecked
  if (listed === undefined) return [];
  const hasId = (file: string): boolean => {
    const path = join(folder, file);
    if (spec.id === "") return false;
    const text = readFileSync(path, "utf8");
    return text.includes(spec.id) && parseSpec(path, text, undefined).id === spec.id;
  };
  const sameId = listed.filter(hasId);
  return [["35", one("files with its id", { file: spec.fileName, sameId })]];
}

/** The lemmas a Dafny file holds, each under the last module opened above it. */
function lemmasIn(text: string): string[] {
  const names: string[] = [];
  let module = "";
  for (const line of text.split("\n")) {
    module = /^\s*(?:abstract\s+)?module\s+(?:\{:[^}]*\}\s*)*([\w.]+)/.exec(line)?.[1] ?? module;
    const lemma = /^\s*(?:(?:ghost|static|twostate)\s+)*lemma\s+(?:\{:[^}]*\}\s*)*([\w'?]+)/.exec(
      line,
    );
    if (lemma) names.push(`${module}.${lemma[1]}`);
  }
  return names;
}

/** SPD-1-36's facts: the lemmas each rule names, and those of the same modules in the repo. */
function lemmaCases(spec: Spec): [string, Case[]][] {
  const byLemma = spec.rules.filter((r) => !r.retired && r.parts.byLemma !== "");
  if (byLemma.length === 0) return [["36", []]];
  const folder = dirname(spec.path);
  const files = repoFiles(folder, ".dfy");
  // Outside a git repo there is no list of files, so the rule is left unchecked
  if (files === undefined) return [];
  const every = files.flatMap((file) => lemmasIn(readFileSync(join(folder, file), "utf8")));
  const moduleOf = (lemma: string): string => lemma.slice(0, lemma.lastIndexOf("."));
  const cases = byLemma.map((rule) => {
    const named = lemmasNamed(rule);
    const modules = new Set(named.map(moduleOf));
    const lemmas = every.filter((lemma) => modules.has(moduleOf(lemma)));
    return { where: rule.id, facts: { named, lemmas } };
  });
  return [["36", cases]];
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
    // SPD-1-18 and 37 are about a checker and its facts, not a spec: their examples test this one
    const cases = new Map([
      ...ownCases(spec),
      ...folderCases(spec),
      ...copyCases(spec),
      ...lemmaCases(spec),
      ...earlierCases(spec, before),
      ["18", exampleCases(of, "18")] as const,
      ["21", defaults] as const,
      // Whether an excuse for it is needed is for `facts` to say
      ...("SPD-1-37" in spec.excuses ? [] : [["37", exampleCases(of, "37")] as const]),
    ]);
    const { verbose } = options;
    const report = judge({ rules: spd1, of, excuses: spec.excuses, cases, verbose });
    const blocked = report.blocked || spec.problems.length > 0;
    total.blocked ||= blocked;
    total.lines.push(
      `${spec.fileName} (${spec.status || "no status"}): ${blocked ? "BLOCKED" : "ok"}`,
      ...spec.problems.map((p) => `  cannot read: ${p}`),
      ...report.lines,
      ...provedAtGate(spec.rules),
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

const isText = (value: unknown): value is string =>
  typeof value === "string" && value.trim() !== "";

const CASE =
  'each case must be { "where": "...", "facts": { ... } }, with a "subject" where the rule is ' +
  'judged by subject, or { "subject": "...", "leftOut": "<why>" }';

/** The facts file's cases of one rule, and the subjects it says the rule is not about. */
interface Read {
  found: Case[];
  leftOut: string[];
}

/** One case, or undefined for a value that is none. */
function caseOf({ where, facts, subject, leftOut }: Facts): Case | undefined {
  if (typeof where !== "string" || facts === undefined || leftOut !== undefined) return undefined;
  if (subject === undefined) return { where, facts };
  return isText(subject) ? { where, facts, subject } : undefined;
}

function readCases(list: unknown, id: string): Read {
  if (!Array.isArray(list)) throw new UserError(`${id}: expected a list of cases`);
  const read: Read = { found: [], leftOut: [] };
  for (const item of list as unknown[]) {
    const value = isRecord(item) ? item : {};
    const { subject, leftOut, facts } = value;
    if (isText(subject) && isText(leftOut) && facts === undefined) {
      read.leftOut.push(subject);
      continue;
    }
    const found = caseOf(value);
    if (!found) throw new UserError(`${id}: ${CASE}`);
    read.found.push(found);
  }
  return read;
}

/** The list of all subjects in the facts; undefined when they give none. */
function subjectList(subjects: unknown): string[] | undefined {
  if (subjects === undefined) return undefined;
  if (!Array.isArray(subjects) || !subjects.every(isText))
    throw new UserError("subjects: expected a list of names");
  return subjects;
}

const unique = (names: string[]): string[] => [...new Set(names)];

/** `facts`: what was read from the real system, against the spec's generated rules. */
export function checkFacts(spec: Spec, rules: Rules, facts: unknown, verbose: boolean): Report {
  if (!inForce(spec))
    throw new UserError(`${spec.id} is retired: no system is judged by its rules`);
  checkExamples(spec, rules);
  if (!isRecord(facts)) throw new UserError("the facts must be an object, keyed by rule id");
  const { subjects, ...lists } = facts;
  const read = new Map<Rule, Read>();
  for (const [id, list] of Object.entries(lists)) {
    const rule = spec.rules.find((r) => r.id === id && !r.retired);
    if (!rule) throw new UserError(`${id} is not a rule of ${spec.id}`);
    read.set(rule, readCases(list, id));
  }
  const cases = new Map([...read].map(([rule, { found }]) => [rule.number, found]));
  const report = judge({ rules, of: spec, excuses: spec.excuses, cases, verbose });
  addSubjects(report, spec, read, subjectList(subjects), verbose);
  report.lines.unshift(`${spec.id} ${spec.version}: ${report.blocked ? "BLOCKED" : "ok"}`);
  return report;
}

/** SPD-1-37's verdict: whether each rule judged by subject accounts for every one of them. */
function addSubjects(
  report: Report,
  spec: Spec,
  read: Map<Rule, Read>,
  subjects: string[] | undefined,
  verbose: boolean,
): void {
  const each = [...read].map(([{ id }, { found, leftOut }]) => {
    const judged = unique(found.flatMap((c) => c.subject ?? []));
    return { where: id, facts: { subjects: subjects ?? [], judged, leftOut: unique(leftOut) } };
  });
  const bySubject = each.filter(({ facts }) => facts.judged.length + facts.leftOut.length > 0);
  const rule = readSpec(SPD1_PATH).rules.find((r) => r.number === "37")!;
  if (bySubject.length > 0) {
    const outcomes = verdictsOf({ rules: spd1, excuses: spec.excuses }, rule, bySubject);
    for (const outcome of outcomes) addVerdict(report, rule, outcome, verbose);
  }
  const others = each.filter((one) => !bySubject.includes(one)).map(({ where }) => where);
  if (subjects !== undefined && others.length > 0)
    report.lines.push(`  not judged by subject: ${others.join(", ")}`);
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
