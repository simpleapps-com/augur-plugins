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

/** The names in a folder; none when there is no folder. */
export const namesIn = (path: string): string[] => (existsSync(path) ? readdirSync(path) : []);

const FENCE = /^\s*(`{3,}|~{3,})(.*)$/;

/** A Markdown text's lines outside code blocks. A block ends at a bare fence as long as its first. */
export function proseLines(text: string): string[] {
  const prose: string[] = [];
  let open = "";
  for (const line of text.split("\n")) {
    const [, fence = "", rest = ""] = FENCE.exec(line) ?? [];
    if (open === "") {
      if (fence === "") prose.push(line);
      open = fence;
    } else if (fence.startsWith(open) && rest.trim() === "") open = "";
  }
  return prose;
}

export function foldersIn(path: string): string[] {
  if (!existsSync(path)) return [];
  const entries = readdirSync(path, { withFileTypes: true });
  return entries.filter((entry) => entry.isDirectory()).map((entry) => entry.name);
}
