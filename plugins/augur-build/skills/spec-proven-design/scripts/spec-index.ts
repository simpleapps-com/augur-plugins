// The index of a folder of specs, in the folder's README.md between two marks. Whether it matches
// its specs is SPD-1-33's to say; this file builds the lines, and reads and writes them.
import { existsSync, readdirSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";

import { readSpec, type Spec, spd1 } from "./spec-file.ts";
import { UserError } from "./spec-rules.ts";

const OPEN = "<!-- spec-proven index: generated, do not edit -->";
const CLOSE = "<!-- /spec-proven index -->";
const HEAD = [
  "| Spec | Title | Status | Version | Depends on | Needed by |",
  "|------|-------|--------|---------|------------|-----------|",
];

/** The specs of a folder, by the ids its files are named by, in order. */
export function specsIn(folder: string): Spec[] {
  if (!existsSync(folder)) throw new UserError(`${folder}: no such folder`);
  return readdirSync(folder)
    .filter((file) => file.endsWith(".md") && spd1.call("IsSpecId", file.slice(0, -3)))
    .sort((a, b) => a.localeCompare(b, "en", { numeric: true }))
    .map((file) => readSpec(join(folder, file)));
}

const cell = (text: string): string => text.replaceAll("|", "\\|");

/** The index as the folder's specs are now. */
export function currentIndex(folder: string): string[] {
  const specs = specsIn(folder);
  const row = (spec: Spec): string => {
    const needs = spec.dependsOn.map((d) => d.id);
    const neededBy = specs.filter((s) => s.dependsOn.some((d) => d.id === spec.id));
    const cells = [
      `[${spec.id}](${spec.fileName})`,
      spec.title,
      spec.status,
      spec.version,
      needs.join(", "),
      neededBy.map((s) => s.id).join(", "),
    ];
    return `| ${cells.map(cell).join(" | ")} |`;
  };
  return [...HEAD, ...specs.map(row)];
}

interface Page {
  before: string[];
  index: string[];
  after: string[];
}

/** The README.md around and between the marks; undefined when it is not there or has no marks. */
function readPage(path: string): Page | undefined {
  if (!existsSync(path)) return undefined;
  const lines = readFileSync(path, "utf8").split(/\r?\n/);
  const open = lines.indexOf(OPEN);
  const close = lines.indexOf(CLOSE, open);
  if (open < 0 || close < 0) return undefined;
  return {
    before: lines.slice(0, open),
    index: lines.slice(open + 1, close),
    after: lines.slice(close + 1),
  };
}

const pageOf = (folder: string): string => join(folder, "README.md");

/** The index as README.md has it; empty when it has none. */
export const writtenIndex = (folder: string): string[] => readPage(pageOf(folder))?.index ?? [];

/** `index`: writes README.md's index; with `check`, only says whether it is out of date. */
export function writeIndex(folder: string, check: boolean): { path: string; stale: boolean } {
  const path = pageOf(folder);
  const index = currentIndex(folder);
  const stale = writtenIndex(folder).join("\n") !== index.join("\n");
  if (check || !stale) return { path, stale };
  const page = readPage(path);
  if (!page && existsSync(path))
    throw new UserError(
      `${path} has no index yet: add these two lines where it goes\n${OPEN}\n${CLOSE}`,
    );
  const { before, after } = page ?? { before: ["# Specs", ""], after: [""] };
  writeFileSync(path, [...before, OPEN, ...index, CLOSE, ...after].join("\n"));
  return { path, stale };
}
