#!/usr/bin/env node

// Plugin validator for the augur marketplace. Catches what `claude plugin validate` does not. The
// rules for this repo are the specs AP-2 to AP-6 (`specs/`), which `scripts/specs.ts` checks; this
// script checks the rest:
//   - .mcp.json is JSON with an `mcpServers` object: AP-3 judges the connectors found in it, and an
//     unreadable file has none (`claude plugin validate .` passes such a file, Claude Code 2.1.358)
//   - proofs: every proved file is listed in LemmaScript-files.txt, and no hand-written Dafny
//     uses assume, {:axiom}, {:verify false}, {:trusted} or expect in its code (a comment or a
//     string or character literal may name them)
//
// Rules: wiki/Development.md. Decisions about a value are proved functions in `rules.ts`
// (model: models/Marketplace.dfy); the ones still made here are listed in wiki Proofs, "Not yet
// proved", until they move there. Run with Node's type stripping: `node scripts/validate.ts`, from
// the repo root.
// `validate(root)` is exported for scripts/validate.test.ts.

import { realpathSync } from "node:fs";
import { readdir, readFile, stat } from "node:fs/promises";
import { join } from "node:path";
import { pathToFileURL } from "node:url";

import { escapesProof, isAdded, listedFile } from "./rules.ts";

/** One validation run: the paths it reads and what it found. */
interface Run {
  root: string;
  pluginsDir: string;
  errors: string[];
}

export interface Result {
  errors: string[];
  pluginCount: number;
}

/** A directory's entries, sorted so reports are stable on every filesystem; [] when it does not exist. */
async function listDir(dir: string): Promise<string[]> {
  try {
    return (await readdir(dir)).sort();
  } catch {
    return [];
  }
}

/** A file's text; null when it does not exist. */
async function readText(path: string): Promise<string | null> {
  try {
    return await readFile(path, "utf8");
  } catch {
    return null;
  }
}

/** The plugin folders under plugins/. */
async function listPlugins(run: Run): Promise<string[]> {
  const plugins: string[] = [];
  for (const name of await listDir(run.pluginsDir)) {
    if ((await stat(join(run.pluginsDir, name))).isDirectory()) plugins.push(name);
  }
  return plugins;
}

/** Every `.mcp.json` can be read, so AP-3 (specs/AP-3.md) sees each connector in it. */
async function checkConnectorFiles(run: Run, plugins: string[]): Promise<void> {
  for (const plugin of plugins) {
    const rel = `plugins/${plugin}/.mcp.json`;
    const text = await readText(join(run.root, rel));
    if (text !== null && !holdsServers(text))
      run.errors.push(`${rel} MUST be JSON with an "mcpServers" object`);
  }
}

function holdsServers(text: string): boolean {
  try {
    const { mcpServers } = JSON.parse(text) as { mcpServers?: unknown };
    return typeof mcpServers === "object" && mcpServers !== null && !Array.isArray(mcpServers);
  } catch {
    return false;
  }
}

/** The lines of `text` that `base` lacks: what was added by hand to a generated file (proved
    isAdded). */
function addedLines(text: string, base: string): string[] {
  const generated = base.split("\n");
  return text.split("\n").filter((line) => isAdded(line, generated));
}

/**
 * Proofs: every `//@ backend dafny` file is listed in LemmaScript-files.txt, and no hand-written
 * Dafny (the models, the links, and what was added to a generated `.dfy`) escapes the proof.
 */
async function checkProofs(run: Run, plugins: string[]): Promise<void> {
  const listed = new Set(
    ((await readText(join(run.root, "LemmaScript-files.txt"))) ?? "").split("\n").map(listedFile),
  );
  for (const dir of await scriptDirs(run, plugins)) {
    for (const file of await listDir(join(run.root, dir)))
      await checkProofScript(run, `${dir}/${file}`, listed);
  }
  await checkModels(run);
}

/** The repo's own scripts, each plugin's (a mod's proved rules ship with it), and each skill's. */
async function scriptDirs(run: Run, plugins: string[]): Promise<string[]> {
  const dirs = ["scripts"];
  for (const plugin of plugins) {
    dirs.push(`plugins/${plugin}/scripts`);
    for (const skill of await listDir(join(run.root, "plugins", plugin, "skills")))
      dirs.push(`plugins/${plugin}/skills/${skill}/scripts`);
  }
  return dirs;
}

/** One script: a proved `.ts` is listed; a `.dfy` adds no escape to its `.dfy.gen`. */
async function checkProofScript(run: Run, rel: string, listed: Set<string>): Promise<void> {
  const path = join(run.root, rel);
  if (rel.endsWith(".ts") && !listed.has(rel)) {
    if ((await readFile(path, "utf8")).startsWith("//@ backend dafny"))
      run.errors.push(`${rel} is proved but not listed in LemmaScript-files.txt`);
  }
  if (rel.endsWith(".dfy")) {
    const base = (await readText(`${path}.gen`)) ?? "";
    checkEscapes(run, rel, addedLines(await readFile(path, "utf8"), base));
  }
}

/** The models and links are hand-written throughout: no line may escape the proof. */
async function checkModels(run: Run): Promise<void> {
  for (const dir of ["models", "models/links"]) {
    for (const file of await listDir(join(run.root, dir))) {
      if (!file.endsWith(".dfy")) continue;
      const text = await readFile(join(run.root, dir, file), "utf8");
      checkEscapes(run, `${dir}/${file}`, text.split("\n"));
    }
  }
}

/** A line escapes the proof when its code, not a comment or a literal, holds a construct Dafny
    takes on trust (rules.ts `escapesProof`). */
function checkEscapes(run: Run, rel: string, lines: string[]): void {
  for (const line of lines) {
    if (escapesProof(line)) run.errors.push(`${rel} escapes the proof: ${line.trim()}`);
  }
}

/** Validate the repo at `root`. */
export async function validate(root: string): Promise<Result> {
  const run: Run = {
    root,
    pluginsDir: join(root, "plugins"),
    errors: [],
  };
  const plugins = await listPlugins(run);
  // A run in the wrong folder never passes
  if (plugins.length === 0) run.errors.push("No plugin folder in plugins/");
  await checkConnectorFiles(run, plugins);
  await checkProofs(run, plugins);
  return { errors: run.errors, pluginCount: plugins.length };
}

/** The report `pnpm validate` prints, and its exit code. */
export function report({ errors, pluginCount }: Result): { text: string; exitCode: number } {
  if (errors.length) {
    const lines = [`FAIL (${errors.length}):`, ...errors.map((e) => `  - ${e}`)];
    return { text: lines.join("\n"), exitCode: 1 };
  }
  return { text: `PASS: ${pluginCount} plugin(s) validated`, exitCode: 0 };
}

// Run only when executed directly, not when imported by the tests. Node resolves symlinks for
// import.meta.url, so resolve argv[1] too, or a run through a symlink would silently validate nothing
if (import.meta.url === pathToFileURL(realpathSync(String(process.argv[1]))).href) {
  const { text, exitCode } = report(await validate(process.cwd()));
  console.log(text);
  process.exitCode = exitCode;
}
