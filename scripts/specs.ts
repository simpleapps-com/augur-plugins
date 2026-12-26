#!/usr/bin/env node

// This repo's specs (`specs/AP-<n>.md`) and the method's own, SPD-1. Two commands:
//   check [--since <git revision>] [--verbose]
//     every spec against SPD-1, then this repo's facts against each AP spec's generated rules.
//     Needs only Node; `pnpm quality` and CI run it
//   generate [--check]
//     every spec's example lemmas and JavaScript, from its model (needs Dafny); `--check` compares
//
// It decides nothing: it reads files, and the generated rules judge what it read. The commands and
// their exit codes are the spec-proven-design skill's: 0 nothing blocks, 1 blocked or out of date,
// 2 could not run. A new spec's facts are added to `GATHER`; AP-1-3 blocks until they are.

import { createHash } from "node:crypto";
import { existsSync, readFileSync, realpathSync } from "node:fs";
import { dirname, join, relative } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

import { checkFacts } from "../plugins/augur-build/skills/spec-proven-design/scripts/spec-check.ts";
import {
  type Result,
  runSpec,
} from "../plugins/augur-build/skills/spec-proven-design/scripts/spec-cli.ts";
import {
  isProved,
  readSpec,
  type Rule,
  SPD1_PATH,
  spd1,
  type Spec,
} from "../plugins/augur-build/skills/spec-proven-design/scripts/spec-file.ts";
import {
  examplesText,
  modelMark,
  readModel,
} from "../plugins/augur-build/skills/spec-proven-design/scripts/spec-generate.ts";
import { specsIn } from "../plugins/augur-build/skills/spec-proven-design/scripts/spec-index.ts";
import {
  type Facts,
  Rules,
  UserError,
} from "../plugins/augur-build/skills/spec-proven-design/scripts/spec-rules.ts";
import { bannedPath, type Cases, filesUnder, proseLines, wikiOf } from "./facts.ts";
import { instructionFacts } from "./instruction-facts.ts";
import { marketplaceFacts } from "./marketplace-facts.ts";
import { pageFacts, RULE_WORDS } from "./page-facts.ts";
import { pluginFacts } from "./plugin-facts.ts";
import { skillFacts } from "./skill-facts.ts";

const USAGE = `usage:
  node scripts/specs.ts check [--since <git revision>] [--verbose]
  node scripts/specs.ts generate [--check]`;

const NO_WIKI = "no wiki beside this repo: its pages were not checked (AP-1-7, AP-1-8, AP-5, AP-6)";
const NO_LIST =
  "no list of banned strings beside this repo: nothing was checked for them (AP-5-4, AP-6-13)";

/** The facts of each spec but AP-1, whose facts are the specs themselves (`ap1Cases`). */
const GATHER: Record<string, (root: string) => Cases> = {
  "AP-2": marketplaceFacts,
  "AP-3": pluginFacts,
  "AP-4": skillFacts,
  "AP-5": pageFacts,
  "AP-6": instructionFacts,
};

/** What a run reads: the repo, its AP specs, and SPD-1's report on them. */
interface Run {
  root: string;
  specs: Spec[];
  spdReport: string;
}

/** The files a spec's proof and rules are in: `AP-1` has `Ap1.dfy`, `Ap1Examples.dfy`, `ap1.cjs`. */
interface Files {
  model: string;
  examples: string;
  js: string;
}

function filesOf(root: string, spec: string, jsFolder: string): Files {
  const stem = spec.replace("-", "").toLowerCase();
  const name = stem.charAt(0).toUpperCase() + stem.slice(1);
  return {
    model: join(root, "models", `${name}.dfy`),
    examples: join(root, "models", `${name}Examples.dfy`),
    js: join(jsFolder, `${stem}.cjs`),
  };
}

/** An AP spec's files, by its file's name: its id can be wrong, and is judged by AP-1-2. */
const apFiles = (root: string, spec: Spec): Files =>
  filesOf(root, spec.fileName.replace(/\.md$/, ""), join(root, "specs"));

const inForce = (spec: Spec): boolean => spd1.call("InForce", spec.status) === true;

const provedIds = (spec: Spec): string[] =>
  spec.rules.filter((rule) => !rule.retired && isProved(rule)).map((rule) => rule.id);

// ---------------------------------------------------------------- the facts of AP-1

const sha256 = (text: string): string => createHash("sha256").update(text).digest("hex");

const textAt = (path: string): string | undefined =>
  existsSync(path) ? readFileSync(path, "utf8") : undefined;

/** AP-1-5: what a spec's generated files are, beside what they would be now. */
function generatedCases(root: string, spec: Spec): Cases[string] {
  if (provedIds(spec).length === 0) return [];
  const files = apFiles(root, spec);
  const model = readModel(files.model);
  const js = textAt(files.js)?.split("\n");
  const examples = textAt(files.examples);
  return [
    {
      where: relative(root, files.js),
      facts: {
        recorded: js?.find((line) => line.startsWith("// Model: ")) ?? "no file",
        current: modelMark(model),
      },
    },
    {
      where: relative(root, files.examples),
      facts: {
        recorded: examples === undefined ? "no file" : sha256(examples),
        current: sha256(examplesText(spec, model, relative(dirname(files.examples), files.model))),
      },
    },
  ];
}

const inUseOf = (specs: Spec[]): Rule[] =>
  specs.filter(inForce).flatMap((spec) => spec.rules.filter((rule) => !rule.retired));

/** Every page and script that can cite a rule, with its text outside code blocks. */
function readersOf(root: string): { where: string; text: string }[] {
  const under = (folder: string, wanted: RegExp): string[] =>
    existsSync(folder)
      ? filesUnder(folder)
          .filter((file) => wanted.test(file))
          .map((file) => join(folder, file))
      : [];
  const files = [
    join(root, "README.md"),
    ...under(join(root, ".claude"), /\.md$/),
    ...under(join(root, "scripts"), /(?<!\.test)\.ts$/),
    ...under(join(root, "specs"), /\.md$/),
    ...under(wikiOf(root), /\.md$/),
  ];
  return files.map((file) => {
    const text = textAt(file) ?? "";
    return {
      where: relative(root, file),
      text: file.endsWith(".md") ? proseLines(text).join("\n") : text,
    };
  });
}

/** AP-1-8: the rule ids each page and script cites, beside the rules in use. */
function citedCases(root: string, specs: Spec[]): Cases[string] {
  const inUse = inUseOf([readSpec(SPD1_PATH), ...specs]).map((rule) => rule.id);
  return readersOf(root).flatMap(({ where, text }) => {
    // A rule's own heading cites nothing: a retired rule keeps its number there
    const read = text.replaceAll(/^### (?:SPD|AP)-\d+-\d+ /gm, "");
    const cited = [...new Set(read.match(/\b(?:SPD|AP)-\d+-\d+\b/g))];
    return cited.length > 0 ? [{ where, facts: { cited, inUse } }] : [];
  });
}

const oneLine = (text: string): string => text.replaceAll(/\s+/g, " ").trim();

/** AP-1-7: each page's sentences that have a rule word, beside the rules in use. */
function copiedCases(root: string, specs: Spec[]): Cases[string] {
  const rules = inUseOf(specs).map((rule) => oneLine(rule.text));
  return readersOf(root)
    .filter(({ where }) => !where.startsWith("specs/"))
    .flatMap(({ where, text }) => {
      const said = text
        // The marks of a comment, a list, a quote or a table are no part of a sentence
        .replaceAll(/^\s*(?:\/\/|\/?\*+|[->]|\d+\.)\s+/gm, (mark) =>
          /[->\d]/.test(mark) ? "\n\n" : "",
        )
        .split(/\n\s*\n|(?<=[.!?])\s+|\|/)
        .map(oneLine)
        .filter((sentence) => sentence.search(RULE_WORDS) >= 0);
      return said.length > 0 ? [{ where, facts: { said, rules } }] : [];
    });
}

/** AP-1's facts: the AP specs themselves. `others` has the facts gathered for each other spec. */
function ap1Cases({ root, specs, spdReport }: Run, others: Map<string, Cases>): Cases {
  const each = (facts: (spec: Spec) => Facts): Cases[string] =>
    specs.map((spec) => ({ where: spec.fileName, facts: facts(spec) }));
  const versions = each(({ version }) => ({ version }));
  const cases: Cases = {
    "AP-1-1": versions,
    "AP-1-2": each(({ id }) => ({ id })),
    "AP-1-3": [],
    "AP-1-4": [],
    "AP-1-5": specs.flatMap((spec) => generatedCases(root, spec)),
    "AP-1-7": copiedCases(root, specs),
    "AP-1-8": citedCases(root, specs),
  };
  const given = [cases, ...others.values()].flatMap((facts) => Object.keys(facts));
  cases["AP-1-3"] = each((spec) => ({
    proved: inForce(spec) ? provedIds(spec) : [],
    given: given.filter((id) => id.startsWith(`${spec.id}-`)),
  }));
  // Who checked each spec, read from what each checker looked at: SPD-1's report has a line
  // `<file> (<status>): ...` for each spec, and AP-1 judges the versions gathered above
  const checked = [
    { id: "SPD-1", files: spdReport.split("\n").map((line) => line.split(" (")[0]) },
    { id: "AP-1", files: versions.map(({ where }) => where) },
  ];
  cases["AP-1-4"] = each(({ fileName }) => ({
    heldTo: checked.filter(({ files }) => files.includes(fileName)).map(({ id }) => id),
  }));
  return cases;
}

// ---------------------------------------------------------------- the commands

/** One result from several: every report, and the worst exit code. */
function joined(results: Result[]): Result {
  return {
    code: Math.max(...results.map((r) => r.code)),
    output: results.map((r) => r.output).join("\n"),
  };
}

function judge(root: string, spec: Spec, cases: Cases, verbose: boolean): Result {
  const { js } = apFiles(root, spec);
  if (!existsSync(js)) throw new UserError(`${js}: no such file; run "pnpm run specs"`);
  const report = checkFacts(spec, new Rules(js), cases, verbose);
  return { code: report.blocked ? 1 : 0, output: report.lines.join("\n") };
}

function check(root: string, args: string[]): Result {
  const specs = specsIn(join(root, "specs"));
  const ap1 = specs.find((spec) => spec.fileName === "AP-1.md");
  if (!ap1) throw new UserError(`${join(root, "specs", "AP-1.md")}: no such file`);
  const spd = runSpec(["check", SPD1_PATH, ...specs.map((spec) => spec.path), ...args]);
  if (spd.code === 2) return spd;

  const verbose = args.includes("--verbose");
  const others = specs.flatMap((spec) => {
    const gather = GATHER[spec.id];
    return gather && inForce(spec) ? [{ spec, cases: gather(root) }] : [];
  });
  const given = new Map(others.map(({ spec, cases }) => [spec.id, cases]));
  return joined([
    spd,
    judge(root, ap1, ap1Cases({ root, specs, spdReport: spd.output }, given), verbose),
    ...others.map(({ spec, cases }) => judge(root, spec, cases, verbose)),
    ...(existsSync(wikiOf(root)) ? [] : [{ code: 0, output: NO_WIKI }]),
    ...(existsSync(bannedPath(root)) ? [] : [{ code: 0, output: NO_LIST }]),
  ]);
}

function generate(root: string, args: string[]): Result {
  const specs = specsIn(join(root, "specs")).filter((spec) => provedIds(spec).length > 0);
  const targets: [string, Files][] = [
    [SPD1_PATH, filesOf(root, "SPD-1", join(dirname(SPD1_PATH), "..", "scripts"))],
    ...specs.map((spec): [string, Files] => [spec.path, apFiles(root, spec)]),
  ];
  return joined(
    targets.map(([path, { model, examples, js }]) => {
      const out = ["--model", model, "--examples", examples, "--js", js];
      const { code, output } = runSpec(["generate", path, ...out, ...args]);
      return { code, output: `${relative(root, path)}: ${output}` };
    }),
  );
}

const COMMANDS: Record<string, (root: string, args: string[]) => Result> = { check, generate };

export function runSpecs(root: string, [name = "", ...args]: string[]): Result {
  const command = Object.hasOwn(COMMANDS, name) ? COMMANDS[name] : undefined;
  if (!command) return { code: 2, output: USAGE };
  try {
    return command(root, args);
  } catch (error) {
    if (error instanceof UserError) return { code: 2, output: error.message };
    throw error;
  }
}

// Run only when executed directly, not when imported by the tests (as in validate.ts)
if (import.meta.url === pathToFileURL(realpathSync(String(process.argv[1]))).href) {
  const root = fileURLToPath(new URL("..", import.meta.url));
  const { code, output } = runSpecs(root, process.argv.slice(2));
  console.log(output);
  process.exitCode = code;
}
