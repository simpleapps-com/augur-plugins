// Generates two files from a spec and its Dafny model: a lemma for each example in the spec, and
// the JavaScript of the model's rules. Dafny does the translation; nothing generated is edited.
import { execFileSync } from "node:child_process";
import { createHash } from "node:crypto";
import {
  copyFileSync,
  existsSync,
  mkdtempSync,
  readFileSync,
  rmSync,
  writeFileSync,
} from "node:fs";
import { tmpdir } from "node:os";
import { basename, dirname, join, relative } from "node:path";
import { fileURLToPath } from "node:url";

import { isProved, levelOf, type Rule, type Spec } from "./spec-file.ts";
import { isJsonType, isRecord, type Params, UserError } from "./spec-rules.ts";

const SCRIPTS = dirname(fileURLToPath(import.meta.url));
const DAFNY_LIMIT_MS = 180_000;

export interface Model {
  path: string;
  text: string;
  module: string;
  rules: Map<string, Params>;
  lemmas: Set<string>;
}

/** The model's module, its `R<n>` predicates and its lemmas, from its text. */
export function readModel(path: string): Model {
  if (!existsSync(path)) throw new UserError(`${path}: no such file`);
  const text = readFileSync(path, "utf8");
  const module = /^module (\w+)/m.exec(text)?.[1];
  if (!module) throw new UserError(`${path} has no "module <name>" line`);
  const rules = new Map<string, Params>();
  for (const [, number, list] of text.matchAll(/^\s*predicate R(\d+)\(([^)]*)\)/gm))
    rules.set(String(number), paramsOf(String(list), `R${number}`));
  const lemmas = new Set([...text.matchAll(/^\s*lemma (\w+)/gm)].map((m) => String(m[1])));
  return { path, text, module, rules, lemmas };
}

function paramsOf(list: string, where: string): Params {
  return list
    .split(",")
    .filter((part) => part.trim() !== "")
    .map((part) => {
      const [name, type] = part.split(":").map((s) => s.trim());
      if (!isJsonType(String(type)))
        throw new UserError(
          `${where}: ${name} has type ${type}; an example can hold string, int, nat, bool and seq<...>`,
        );
      return [String(name), String(type)];
    });
}

/** Where one rule and the model do not match. */
function mismatches(rule: Rule, model: Model): string[] {
  const predicate = `"predicate R${rule.number}(...)"`;
  const broken = rule.parts.brokenCase.replaceAll("`", "");
  const wrong: string[] = [];
  if (broken !== "" && !model.lemmas.has(broken))
    wrong.push(`${rule.id} names the broken case ${broken}, which is no lemma of the model`);
  if (isProved(rule) && !model.rules.has(rule.number)) wrong.push(`${rule.id} has no ${predicate}`);
  if (!isProved(rule) && model.rules.has(rule.number))
    wrong.push(`${rule.id} has a ${predicate} and no Proof line`);
  if (isProved(rule) && levelOf(rule) === "MAY" && !model.lemmas.has(`R${rule.number}EveryChoice`))
    wrong.push(`${rule.id} is a MAY and has no "lemma R${rule.number}EveryChoice()"`);
  return wrong;
}

/** The rules with a proof, once every rule and predicate has been matched with the other. */
function matchUp(spec: Spec, model: Model): Rule[] {
  const active = spec.rules.filter((r) => !r.retired);
  const wrong = active.flatMap((rule) => mismatches(rule, model));
  for (const number of model.rules.keys())
    if (!spec.rules.some((r) => r.number === number))
      wrong.push(`R${number} is no rule of ${spec.fileName}`);
  if (wrong.length > 0) throw new UserError(`${model.path}:\n  ${wrong.join("\n  ")}`);
  return active.filter(isProved);
}

/** A JSON text as a Dafny string literal: every character but plain ASCII by its code. */
function literal(text: string): string {
  const codes = Array.from({ length: text.length }, (_, i) => text.charCodeAt(i));
  const chars = codes.map((code) => {
    const plain = code >= 32 && code < 127 && code !== 34 && code !== 92;
    return plain ? String.fromCharCode(code) : `\\u${code.toString(16).padStart(4, "0")}`;
  });
  return `"${chars.join("")}"`;
}

function dafnyValue(value: unknown): string {
  if (Array.isArray(value)) return `[${value.map(dafnyValue).join(", ")}]`;
  return typeof value === "string" ? literal(value) : String(value);
}

function callOf(rule: Rule, params: Params, example: unknown): string {
  const names = params.map(([name]) => name);
  const values = isRecord(example) ? example : {};
  const fits =
    isRecord(example) &&
    Object.keys(values).length === names.length &&
    names.every((name) => Object.hasOwn(values, name));
  if (!fits) throw new UserError(`${rule.id}: an example's keys must be ${names.join(", ")}`);
  const args = names.map((name) => `${name} := ${dafnyValue(values[name])}`);
  return `M.R${rule.number}(${args.join(", ")})`;
}

/** The lemmas: each good example meets its rule, and each broken one does not. */
export function examplesText(spec: Spec, model: Model, include: string): string {
  const lemmas = matchUp(spec, model).flatMap((rule) => {
    const params = model.rules.get(rule.number)!;
    const steps = `R${rule.number}Steps`;
    const body = model.lemmas.has(steps) ? `{ M.${steps}(); }` : "{}";
    const lemma = (side: string, not: string) => (example: unknown, i: number) =>
      `  lemma R${rule.number}${side}${i + 1}()\n    ensures ${not}${callOf(rule, params, example)}\n  ${body}\n`;
    return [...rule.good.map(lemma("Good", "")), ...rule.broken.map(lemma("Broken", "!"))];
  });
  return [
    `// Generated from ${spec.fileName}'s examples by Spec-proven; do not edit.`,
    `include "${include}"`,
    "",
    `module ${model.module}Examples {`,
    `  import M = ${model.module}`,
    "",
    lemmas.join("\n") + "}\n",
  ].join("\n");
}

const END = /^\}\)\(\); \/\/ end of module (\w+)\n/gm;

/** Dafny writes out every module it read: keep the runtime and those the rules reach. */
function pruned(js: string, module: string): string {
  const parts = new Map<string, string>();
  let from = 0;
  for (const match of js.matchAll(END)) {
    parts.set(String(match[1]), js.slice(from, match.index + match[0].length));
    from = match.index + match[0].length;
  }
  const keep = new Set(["_System", module]);
  for (const name of keep) {
    const words = new Set(parts.get(name)!.match(/\w+/g));
    for (const other of parts.keys()) if (words.has(other)) keep.add(other);
  }
  return [...parts].flatMap(([name, part]) => (keep.has(name) ? [part] : [])).join("");
}

function translate(model: Model): string {
  const folder = mkdtempSync(join(tmpdir(), "spec-"));
  try {
    return translateInto(folder, model);
  } finally {
    rmSync(folder, { recursive: true });
  }
}

function translateInto(folder: string, model: Model): string {
  // The proof is a separate run, so a warning about one does not stop the translation
  const proof = ["--no-verify", "--allow-warnings"];
  const flags = ["--unicode-char:false", "--allow-deprecation", "--include-runtime", ...proof];
  try {
    execFileSync(
      "dafny",
      ["translate", "js", model.path, ...flags, "--output", join(folder, "rules")],
      { encoding: "utf8", stdio: "pipe", timeout: DAFNY_LIMIT_MS },
    );
    return readFileSync(join(folder, "rules.js"), "utf8");
  } catch (error) {
    const { stdout, message } = error as { stdout?: string; message: string };
    throw new UserError(`Dafny could not translate ${model.path}:\n${stdout || message}`);
  }
}

export const modelMark = (model: Model): string =>
  `// Model: ${basename(model.path)}, sha256 ${createHash("sha256").update(model.text).digest("hex")}`;

function rulesText(model: Model): string {
  const name = model.module.replaceAll("_", "__");
  const js = pruned(translate(model), name).replace(
    "require('bignumber.js')",
    'require("./bignumber.cjs")',
  );
  const params = Object.fromEntries(model.rules);
  return [
    "// Generated by Spec-proven with Dafny; do not edit.",
    modelMark(model),
    js + `module.exports = { BigNumber, dafny: _dafny, model: ${name}.__default, rules: {`,
    ...Object.entries(params).map(([number, list]) => `  ${number}: ${JSON.stringify(list)},`),
    "} };\n",
  ].join("\n");
}

export interface Outputs {
  examples: string;
  js: string;
}

/** Writes both files; with `check`, only names the ones that are not up to date. */
export function generate(spec: Spec, model: Model, out: Outputs, check: boolean): string[] {
  if (spec.problems.length > 0) throw new UserError(spec.problems.join("\n"));
  const include = relative(dirname(out.examples), model.path).replaceAll("\\", "/");
  const wanted = [
    [out.examples, examplesText(spec, model, include)],
    [out.js, rulesText(model)],
  ] as const;
  const stale = wanted.filter(
    ([path, text]) => !existsSync(path) || readFileSync(path, "utf8") !== text,
  );
  if (!check) {
    for (const [path, text] of stale) writeFileSync(path, text);
    copyLibrary(dirname(out.js));
  }
  return stale.map(([path]) => path);
}

/** The generated file needs one library, so it goes beside it, with its licence. */
function copyLibrary(folder: string): void {
  for (const file of ["bignumber.cjs", "bignumber.LICENCE.md"])
    if (!existsSync(join(folder, file))) copyFileSync(join(SCRIPTS, file), join(folder, file));
}
