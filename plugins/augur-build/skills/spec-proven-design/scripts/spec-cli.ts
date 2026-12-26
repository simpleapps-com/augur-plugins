// The logic of `spec-proven.ts`: reads the arguments, runs one command, and answers with text and an exit
// code: 0 nothing blocks, 1 blocked or out of date, 2 the command could not run.
import { existsSync, readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { parseArgs } from "node:util";

import { checkFacts, checkSpecs, coverage, type Report } from "./spec-check.ts";
import { readSpec } from "./spec-file.ts";
import { generate, readModel } from "./spec-generate.ts";
import { writeIndex } from "./spec-index.ts";
import { Rules, UserError } from "./spec-rules.ts";

export interface Result {
  code: number;
  output: string;
}

const USAGE = `usage:
  spec-proven.ts check <spec.md>... [--since <git revision>] [--verbose]
  spec-proven.ts index <folder> [--format json|yaml] [--check]
  spec-proven.ts generate <spec.md> --model <model.dfy> --examples <out.dfy> --js <out.cjs> [--check]
  spec-proven.ts facts <spec.md> --js <rules.cjs> --facts <facts.json> [--verbose]
  spec-proven.ts coverage <spec.md> --js <rules.cjs> --code <folder>`;

const OPTIONS = {
  check: { type: "boolean", default: false },
  code: { type: "string" },
  examples: { type: "string" },
  facts: { type: "string" },
  format: { type: "string" },
  js: { type: "string" },
  model: { type: "string" },
  since: { type: "string" },
  verbose: { type: "boolean", default: false },
} as const;

type Values = ReturnType<typeof parse>["values"];
type Command = (specs: [string, ...string[]], values: Values) => Report;

function parse(args: string[]) {
  return parseArgs({ args, options: OPTIONS, allowPositionals: true });
}

function need(values: Values, name: "code" | "examples" | "facts" | "js" | "model"): string {
  const value = values[name];
  if (value === undefined) throw new UserError(`--${name} is missing\n${USAGE}`);
  return value;
}

function rulesAt(path: string): Rules {
  if (!existsSync(path))
    throw new UserError(`${path}: no such file; run "spec-proven.ts generate"`);
  return new Rules(path);
}

function jsonAt(path: string): unknown {
  try {
    return JSON.parse(readFileSync(path, "utf8")) as unknown;
  } catch {
    throw new UserError(`${path} is missing or is not JSON`);
  }
}

/** Every file under a folder, but not links, hidden files and folders, or `node_modules`. */
function filesUnder(folder: string): { path: string; text: string }[] {
  if (!existsSync(folder)) throw new UserError(`${folder}: no such folder`);
  return readdirSync(folder, { withFileTypes: true })
    .filter((entry) => !entry.name.startsWith(".") && entry.name !== "node_modules")
    .filter((entry) => entry.isFile() || entry.isDirectory())
    .sort((a, b) => a.name.localeCompare(b.name))
    .flatMap((entry) => {
      const path = join(folder, entry.name);
      return entry.isDirectory() ? filesUnder(path) : [{ path, text: readFileSync(path, "utf8") }];
    });
}

const COMMANDS: Record<string, Command> = {
  check: (specs, values) => checkSpecs(specs, { verbose: values.verbose, since: values.since }),
  generate: ([path], values) => {
    const out = { examples: need(values, "examples"), js: need(values, "js") };
    const model = readModel(need(values, "model"));
    return written(generate(readSpec(path), model, out, values.check), values.check);
  },
  index: ([folder], values) => {
    const { path, stale } = writeIndex(folder, values.check, values.format);
    return written(stale ? [path] : [], values.check);
  },
  facts: ([path], values) => {
    const rules = rulesAt(need(values, "js"));
    return checkFacts(readSpec(path), rules, jsonAt(need(values, "facts")), values.verbose);
  },
  coverage: ([path], values) =>
    coverage(readSpec(path), rulesAt(need(values, "js")), filesUnder(need(values, "code"))),
};

/** What a command that writes files says: what it wrote, or what is out of date. */
function written(stale: string[], check: boolean): Report {
  const verb = check ? "out of date, generate it again" : "written";
  return {
    blocked: check && stale.length > 0,
    lines: stale.length > 0 ? stale.map((file) => `${verb}: ${file}`) : ["up to date"],
  };
}

/** An error for the person to fix, not a fault in these scripts. */
function isTheirs(error: unknown): error is Error {
  const { code } = error as { code?: string };
  return error instanceof UserError || String(code).startsWith("ERR_PARSE_ARGS");
}

export function runSpec(args: string[]): Result {
  try {
    const [name = "", ...rest] = args;
    const command = Object.hasOwn(COMMANDS, name) ? COMMANDS[name] : undefined;
    const { values, positionals } = parse(command ? rest : []);
    const [first, ...others] = positionals;
    if (!command || first === undefined) return { code: 2, output: USAGE };
    const report = command([first, ...others], values);
    return { code: report.blocked ? 1 : 0, output: report.lines.join("\n") };
  } catch (error) {
    if (isTheirs(error)) return { code: 2, output: error.message };
    throw error;
  }
}
