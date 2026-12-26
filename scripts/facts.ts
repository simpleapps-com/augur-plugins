// What the facts of every AP spec are read with: JSON files whose shape is unknown, and folders.
// Nothing here decides; `specs.ts` gives the facts to each spec's generated rules.

import { existsSync, readdirSync, readFileSync } from "node:fs";
import { join, relative } from "node:path";

import {
  type Facts,
  isRecord,
} from "../plugins/augur-build/skills/spec-proven-design/scripts/spec-rules.ts";

/** The cases of each rule, by its id: where each was found, and its facts. */
export type Cases = Record<string, { where: string; facts: Facts }[]>;

export type Json = Record<string, unknown>;

/** What is not an object has no fields. */
export const asObject = (value: unknown): Json => (isRecord(value) ? value : {});

export const asList = (value: unknown): unknown[] => (Array.isArray(value) ? value : []);

/** The JSON at `path`; undefined when there is none, or it cannot be read as JSON. */
export function readJson(path: string): unknown {
  try {
    return JSON.parse(readFileSync(path, "utf8"));
  } catch {
    return undefined;
  }
}

/** A rule's one case. */
export const one = (where: string, facts: Facts): Cases[string] => [{ where, facts }];

/** Every file of a folder, by its path from it, with `/` on every system. */
export function filesUnder(path: string): string[] {
  const entries = readdirSync(path, { recursive: true, withFileTypes: true });
  return entries
    .filter((entry) => entry.isFile())
    .map((entry) => relative(path, join(entry.parentPath, entry.name)).replaceAll("\\", "/"));
}

/** The wiki, a repo of its own beside this one; CI has none. */
export const wikiOf = (root: string): string => join(root, "..", "wiki");

/** The strings this public repo never holds: each committer's own list, beside the repo. */
export const bannedPath = (root: string): string =>
  join(root, "..", ".simpleapps", "banned-strings.txt");

/**
 * Whether each file holds a banned string: the numbers of the lines that do, never the string. As
 * `check-banned-strings.sh` reads the list: one a line, in capitals or not, `#` for a comment.
 */
export function bannedCases(root: string, files: { where: string; path: string }[]): Cases[string] {
  const list = bannedPath(root);
  if (!existsSync(list)) return [];
  const banned = readFileSync(list, "utf8")
    .toLowerCase()
    .split(/\r?\n/)
    .filter((line) => line.trim() !== "" && !/^\s*#/.test(line));
  return files.map(({ where, path }) => {
    const lines = readFileSync(path, "utf8").toLowerCase().split("\n");
    const found = lines.flatMap((line, i) => (banned.some((b) => line.includes(b)) ? [i + 1] : []));
    return { where, facts: { lines: found } };
  });
}

/** The names in a folder; none when there is no folder. */
export const namesIn = (path: string): string[] => (existsSync(path) ? readdirSync(path) : []);

const FENCE = /^\s*(`{3,}|~{3,})(.*)$/;

/** A Markdown text's lines outside code blocks, and how many lines each block has. */
function readLines(text: string): { prose: string[]; blocks: number[] } {
  const prose: string[] = [];
  const blocks: number[] = [];
  let open = "";
  for (const line of text.split("\n")) {
    const [, fence = "", rest = ""] = FENCE.exec(line) ?? [];
    if (open === "") {
      if (fence === "") prose.push(line);
      else blocks.push(0);
      open = fence;
      // A block ends at a bare fence as long as its first
    } else if (fence.startsWith(open) && rest.trim() === "") open = "";
    else blocks[blocks.length - 1]! += 1;
  }
  return { prose, blocks };
}

export const proseLines = (text: string): string[] => readLines(text).prose;

export const blockLengths = (text: string): number[] => readLines(text).blocks;

export function foldersIn(path: string): string[] {
  if (!existsSync(path)) return [];
  const entries = readdirSync(path, { withFileTypes: true });
  return entries.filter((entry) => entry.isDirectory()).map((entry) => entry.name);
}
