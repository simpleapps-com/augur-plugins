// Reads a spec and the JSON file beside it. What a front matter field, a heading and a level are is
// the model's to say (models/Spd1.dfy); this file only walks the lines.
import { existsSync, readFileSync } from "node:fs";
import { basename, dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

import { repoFilesNamed } from "./spec-git.ts";
import { isRecord, Rules, UserError } from "./spec-rules.ts";

const SKILL = join(dirname(fileURLToPath(import.meta.url)), "..");
export const SPD1_PATH = join(SKILL, "specs", "SPD-1.md");

/** SPD-1's own rules, generated from its model. */
export const spd1 = new Rules(join(SKILL, "scripts", "spd1.cjs"));

export interface Rule {
  id: string;
  number: string;
  retired: boolean;
  name: string;
  text: string;
  good: unknown[];
  broken: unknown[];
  /** The lines under its sentence, by label; "" for one it does not have. */
  parts: Parts;
}

/** Each label a rule's line can have (the model's `Labels`), and where its text goes. */
const PARTS = {
  "Applies to": "appliesTo",
  Reason: "reason",
  Proof: "proof",
  "Proof, by lemma": "byLemma",
  "Proof, not built yet": "planned",
  Review: "review",
  "Broken case": "brokenCase",
} as const;
type PartName = (typeof PARTS)[keyof typeof PARTS];
type Parts = Record<PartName, string>;

/** Why a rule is excused: one text for all of it, or one for each subject excused. */
export type Excuse = string | Record<string, string>;

/** Where the system, or the spec, was found wrong, and how that was settled. */
interface Bug {
  id: string;
  found: string;
  settled: string;
}

interface Dependency {
  id: string;
  version: string;
}

export interface Spec {
  path: string;
  fileName: string;
  hasFront: boolean;
  id: string;
  version: string;
  updatedAt: string;
  status: string;
  approvedBy: string;
  dependsOn: Dependency[];
  /** The page's first heading, without the spec's id. */
  title: string;
  rules: Rule[];
  /** The JSON file: its section names, each rule id it lists, its bugs and its excuses. */
  sections: string[];
  listed: string[];
  bugs: Bug[];
  excuses: Record<string, Excuse>;
  /** The outside pages its text links, and the day the JSON file says each page was read. */
  links: string[];
  readOn: Record<string, string>;
  /** The text under the front matter, and the JSON file's, for comparing two copies. */
  body: string;
  json: string;
  /** What could not be read; any of these blocks. */
  problems: string[];
}

/** A generated `Front`, `Heading` or `Part` value. */
type Data = Record<string, unknown>;

/** The lines under one rule's heading. */
interface Block {
  rule: Rule;
  lines: string[];
}

function newRule(id: string, heading: Data): Rule {
  const number = String(heading.dtor_number);
  return {
    id: `${id}-${number}`,
    number,
    retired: Boolean(heading.dtor_retired),
    name: String(heading.dtor_name),
    text: "",
    good: [],
    broken: [],
    parts: {
      appliesTo: "",
      reason: "",
      proof: "",
      byLemma: "",
      planned: "",
      review: "",
      brokenCase: "",
    },
  };
}

/** The generated rules read a text one call per character, so a very long one is refused, not read. */
const LONGEST = 2000;

function shortEnough(text: string, where: string, problems: string[]): string {
  if (text.length <= LONGEST) return text;
  problems.push(`${where} is longer than ${LONGEST} characters`);
  return "";
}

/** Splits the body into rule blocks; a heading inside a code block is text. */
function blocksOf(lines: string[], id: string, problems: string[]): Block[] {
  const blocks: Block[] = [];
  let current: Block | undefined;
  let fenced = false;
  for (const line of lines) {
    if (line.startsWith("```")) fenced = !fenced;
    if (fenced || !/^#{1,6} /.test(line)) {
      current?.lines.push(line);
      continue;
    }
    current = undefined;
    const heading = spd1.call("HeadingOf", shortEnough(line, "a heading", problems), id) as Data;
    if (heading.is_BadHeading) problems.push(`"${line}" is not a rule heading`);
    if (!heading.is_RuleHeading) continue;
    current = { rule: newRule(id, heading), lines: [] };
    blocks.push(current);
  }
  if (fenced) problems.push("a code block is not closed");
  return blocks;
}

function parseJson(text: string, where: string, problems: string[]): Record<string, unknown> {
  try {
    const value: unknown = JSON.parse(text);
    if (isRecord(value)) return value;
  } catch {
    // Reported below, as for any other text that is no object
  }
  problems.push(`${where} is not a JSON object`);
  return {};
}

/** The lines that say something about the rule: `- **<label>:** <text>`. */
function readParts({ rule, lines }: Block, problems: string[]): void {
  const seen = new Set<string>();
  for (const line of lines.filter((l) => l.startsWith("- **"))) {
    const part = spd1.call("PartOf", shortEnough(line, `a line of ${rule.id}`, problems)) as Data;
    if (part.is_BadPart) problems.push(`${rule.id}: "${line}" has a label that no rule's line has`);
    if (!part.is_RulePart) continue;
    const label = String(part.dtor_title) as keyof typeof PARTS;
    if (seen.has(label)) problems.push(`${rule.id} has two "${label}" lines`);
    seen.add(label);
    rule.parts[PARTS[label]] = String(part.dtor_value);
  }
}

/** The rule's text is the first paragraph; its examples are its one `json` code block. */
function ruleOf(block: Block, problems: string[]): Rule {
  const { rule, lines } = block;
  const start = lines.findIndex((line) => line.trim() !== "");
  const paragraph = start < 0 ? [] : lines.slice(start);
  const end = paragraph.findIndex((line) => line.trim() === "" || /^(```|- \*\*)/.test(line));
  const text = (end < 0 ? paragraph : paragraph.slice(0, end)).map((l) => l.trim()).join(" ");
  rule.text = shortEnough(text, `${rule.id}'s text`, problems);

  readParts(block, problems);
  const open = lines.indexOf("```json");
  if (open < 0) return rule;
  const close = lines.indexOf("```", open);
  const json = lines.slice(open + 1, close).join("\n");
  const examples = parseJson(json, `${rule.id}'s example block`, problems);
  if ("good" in examples) rule.good.push(examples.good);
  if ("broken" in examples) rule.broken.push(examples.broken);
  if (lines.includes("```json", close)) problems.push(`${rule.id} has two example blocks`);
  return rule;
}

/**
 * The pages at a web address in the text, each once and without its `#` part. An address in a code
 * block or between backticks is a value, not a link.
 */
function outsidePages(lines: string[]): string[] {
  const pages = new Set<string>();
  let fenced = false;
  for (const line of lines) {
    if (line.startsWith("```")) fenced = !fenced;
    if (fenced) continue;
    for (const [address] of line.replace(/`[^`]*`/g, "").matchAll(/https?:\/\/[^\s<>()[\]"'|]+/gi))
      pages.add(address.replace(/#.*$/, "").replace(/[.,;:!?*_]+$/, ""));
  }
  return [...pages];
}

/** A section of texts by key; anything that is no text is read as an empty one. */
const textsOf = (section: Record<string, unknown>): Record<string, string> =>
  Object.fromEntries(
    Object.entries(section).map(([key, value]) => [key, typeof value === "string" ? value : ""]),
  );

/** The excuses by rule: a text, or a list of texts by subject. An empty list excuses nothing. */
const excusesOf = (section: Record<string, unknown>): Record<string, Excuse> =>
  Object.fromEntries(
    Object.entries(section).map(([id, value]) => [
      id,
      isRecord(value) && Object.keys(value).length > 0
        ? textsOf(value)
        : String(textsOf({ value }).value),
    ]),
  );

/** Reads the JSON file into the spec: more examples, its bugs, its excuses, and the pages read. */
function readSections(spec: Spec): void {
  const file = parseJson(spec.json, `${spec.fileName}'s JSON file`, spec.problems);
  spec.sections = Object.keys(file);
  for (const [section, value] of Object.entries(file)) {
    if (!isRecord(value)) {
      spec.problems.push(`the section "${section}" is not an object`);
      continue;
    }
    // The one section that is keyed by page, and not by rule
    if (section === "links") {
      spec.readOn = textsOf(value);
      continue;
    }
    spec.listed.push(...Object.keys(value));
    if (section === "examples") addExamples(spec, value);
    if (section === "bugs") addBugs(spec, value);
    if (section === "excuses") spec.excuses = excusesOf(value);
  }
}

function addBugs(spec: Spec, section: Record<string, unknown>): void {
  for (const [id, list] of Object.entries(section)) {
    for (const bug of Array.isArray(list) ? (list as unknown[]) : [list]) {
      if (isRecord(bug) && typeof bug.found === "string" && typeof bug.settled === "string")
        spec.bugs.push({ id, found: bug.found, settled: bug.settled });
      else spec.problems.push(`a bug of ${id} is not { "found": "...", "settled": "..." }`);
    }
  }
}

function addExamples(spec: Spec, section: Record<string, unknown>): void {
  for (const [id, value] of Object.entries(section)) {
    const lists = isRecord(value) ? [value.good, value.broken] : [];
    if (!lists.length || !lists.every(Array.isArray)) {
      spec.problems.push(`the extra examples of ${id} are not { "good": [...], "broken": [...] }`);
      continue;
    }
    for (const rule of spec.rules.filter((r) => r.id === id)) {
      rule.good.push(...(lists[0] as unknown[]));
      rule.broken.push(...(lists[1] as unknown[]));
    }
  }
}

function titleOf(body: string[], id: string): string {
  const title = (body.find((line) => line.startsWith("# ")) ?? "").slice(2).trim();
  return title.startsWith(`${id}: `) ? title.slice(id.length + 2) : title;
}

/** A spec from its texts; `json` is undefined when it has no JSON file. */
export function parseSpec(path: string, text: string, json: string | undefined): Spec {
  const lines = text.split(/\r?\n/);
  const problems: string[] = [];
  const close = lines.indexOf("---", 1);
  const head = lines
    .slice(0, close + 1)
    .map((l) => shortEnough(l, "a front matter line", problems));
  const front = spd1.call("FrontOf", spd1.texts(head)) as Data;
  const ids = Array.from(front.dtor_ids as Iterable<string>);
  const versions = Array.from(front.dtor_versions as Iterable<string>);
  const fileName = basename(path);
  const id = String(front.dtor_id);
  const end = front.dtor_present ? close + 1 : 0;
  const spec: Spec = {
    path,
    fileName,
    hasFront: Boolean(front.dtor_present),
    id,
    version: String(front.dtor_version),
    updatedAt: String(front.dtor_updatedAt),
    status: String(front.dtor_status),
    approvedBy: String(front.dtor_approvedBy),
    dependsOn: ids.map((other, i) => ({ id: other, version: String(versions[i]) })),
    title: titleOf(lines.slice(end), id),
    rules: [],
    sections: [],
    listed: [],
    bugs: [],
    excuses: {},
    links: outsidePages(lines.slice(end)),
    readOn: {},
    body: lines.slice(end).join("\n"),
    json: json ?? "",
    problems,
  };
  // A spec with no id is still read, by its file's name, so its rules are checked too
  const headingId = id || fileName.replace(/\.md$/, "");
  spec.rules = blocksOf(lines.slice(end), headingId, spec.problems).map((b) =>
    ruleOf(b, spec.problems),
  );
  if (json !== undefined) readSections(spec);
  return spec;
}

export const jsonPath = (path: string): string => path.replace(/\.md$/, "") + ".json";

export function readSpec(path: string): Spec {
  if (!existsSync(path)) throw new UserError(`${path}: no such file`);
  const json = jsonPath(path);
  return parseSpec(
    path,
    readFileSync(path, "utf8"),
    existsSync(json) ? readFileSync(json, "utf8") : undefined,
  );
}

/**
 * A spec by its id: in the folder of the spec that names it, or else anywhere in its git repo.
 * SPD-1 is this skill's own. A second file with the id is found by SPD-1-35.
 */
export function findSpec(folder: string, id: string): Spec | undefined {
  const beside = join(folder, `${id}.md`);
  if (existsSync(beside)) return readSpec(beside);
  if (id === "SPD-1") return readSpec(SPD1_PATH);
  if (!spd1.call("IsSpecId", id)) return undefined;
  return repoFilesNamed(folder, `${id}.md`)
    .map((file) => readSpec(join(folder, file)))
    .find((spec) => spec.id === id);
}

/** A rule's level, as the model reads its text; "" when it has no key word. */
export const levelOf = (rule: Rule): string => String(spd1.call("LevelIn", rule.text));

/** Whether the rule has a proof: a predicate in the model, and so an answer in the generated rules. */
export const isProved = (rule: Rule): boolean => rule.parts.proof !== "";

/** The lemmas a rule's "Proof, by lemma" line names, each as `<module>.<lemma>`. */
export const lemmasNamed = (rule: Rule): string[] =>
  [...rule.parts.byLemma.matchAll(/`([\w.]+\.[\w'?]+)`/g)].map((match) => String(match[1]));
