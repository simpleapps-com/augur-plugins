// The facts of AP-4, "A skill and its command" (specs/AP-4.md): what each folder in a plugin's
// `skills/` and each file in its `commands/` holds. It decides nothing; `specs.ts` gives these to
// the generated rules.

import { createHash } from "node:crypto";
import { existsSync, readFileSync } from "node:fs";
import { join, posix } from "node:path";

import { UserError } from "../plugins/augur-build/skills/spec-proven-design/scripts/spec-rules.ts";
import { asObject, type Cases, filesUnder, foldersIn, one, proseLines, readJson } from "./facts.ts";
import {
  frontmatterEnd,
  frontmatterFields,
  sharedBlocks,
  sharedMarkers,
  skillNameOf,
  skillRefs,
} from "./rules.ts";

// ---------------------------------------------------------------- a Markdown file

interface Page {
  text: string;
  fields: string[];
  /** A field's value, without quotes; the last of a repeated field, and "" when there is none. */
  value: (field: string) => string;
  body: string;
}

/** A file that is missing is read as an empty one. */
function readPage(path: string): Page {
  const text = existsSync(path) ? readFileSync(path, "utf8") : "";
  const found = frontmatterFields(text);
  const values = new Map(found.map(({ key, value }) => [key, value]));
  const end = frontmatterEnd(text);
  return {
    text,
    fields: found.map(({ key }) => key),
    value: (field) => values.get(field) ?? "",
    body: end < 0 ? text : text.slice(end).replace(/^\n---.*\n?/, ""),
  };
}

const lineCount = (text: string): number => text.trimEnd().split("\n").length;

/**
 * A page's description. One written over several lines is read whole, with the `|` or `>` that
 * starts it, so no part of it goes unjudged.
 */
function descriptionOf({ text, value, body }: Page): string {
  const front = text.slice(0, text.length - body.length);
  const [, more = ""] = /^description:.*\n((?:[ \t]+\S.*\n|[ \t]*\n)+)/m.exec(front) ?? [];
  return [value("description"), ...more.split("\n").map((line) => line.trim())]
    .filter((line) => line !== "")
    .join(" ");
}

const headingsOf = (text: string): string[] =>
  proseLines(text)
    .filter((line) => line.startsWith("## "))
    .map((line) => line.slice(3).trim());

const matches = (text: string, pattern: RegExp): string[] =>
  [...text.matchAll(pattern)].map((match) => String(match[1]));

/** The files a text links, by path, without the part after `#`: `[a](file "title")`, `[a]: file`. */
function linkedFiles(text: string): string[] {
  const prose = proseLines(text)
    .join("\n")
    .replaceAll(/`[^`\n]*`/g, "code");
  return [
    ...matches(prose, /\]\(\s*<?([^)\s>]+)>?(?:\s[^)\n]*)?\)/g),
    ...matches(prose, /^ {0,3}\[[^\]\n]+\]:\s*<?([^\s>]+)/gm),
  ]
    .filter((target) => !/^([a-z]+:|#)/i.test(target))
    .map((target) => posix.normalize(String(target.split("#")[0])));
}

const isMarkdown = (file: string): boolean => file.endsWith(".md");

// ---------------------------------------------------------------- one skill

interface Folder {
  /** Its path from the root, for a report. */
  where: string;
  path: string;
  name: string;
}

function frontmatterCases({ where, path, name: folder }: Folder): Cases {
  const page = readPage(join(path, "SKILL.md"));
  const { fields, value } = page;
  const at = `${where}/SKILL.md`;
  const name = value("name");
  const description = descriptionOf(page);
  return {
    "AP-4-1": one(at, { fields }),
    "AP-4-2": one(at, { name, folder }),
    "AP-4-3": one(at, { name }),
    "AP-4-4": one(at, { name }),
    "AP-4-5": one(at, { characters: description.length }),
    "AP-4-6": one(at, { description }),
  };
}

function fileCases({ where, path }: Folder): Cases {
  const { text, body } = readPage(join(path, "SKILL.md"));
  const at = `${where}/SKILL.md`;
  const files = filesUnder(path);
  const references = files.filter((file) => file.startsWith("references/") && isMarkdown(file));
  const pages = [
    { at, text },
    ...references.map((file) => ({
      at: `${where}/${file}`,
      text: readFileSync(join(path, file), "utf8"),
    })),
  ];
  return {
    "AP-4-7": one(at, { lines: lineCount(body), characters: body.length }),
    "AP-4-8": one(at, { references, named: matches(text, /(references\/[\w./-]+\.md)/g) }),
    "AP-4-9": one(at, { linked: linkedFiles(text), files }),
    "AP-4-10": pages.slice(1).map((page) => ({
      where: page.at,
      facts: { lines: lineCount(page.text), headings: headingsOf(page.text) },
    })),
    "AP-4-11": one(at, { words: matches(text, /(\w*__\w*)/g) }),
    "AP-4-12": one(at, { blocks: sharedBlocks(text).map(({ name }) => name) }),
    "AP-4-20": one(at, { headings: headingsOf(text) }),
    "AP-4-14": pages.map((page) => ({
      where: page.at,
      facts: { marks: sharedMarkers(page.text), blocks: sharedBlocks(page.text).length },
    })),
  };
}

/** Whether each skill of a plugin with a connector can change live data, by the owner's list. */
const LIVE_DATA = "specs/live-data-skills.json";

/** AP-4-19: what the list says of a skill, beside the shared blocks it has. */
function liveDataCases(root: string, plugin: Folder, skills: Folder[]): Cases {
  if (!existsSync(join(plugin.path, ".mcp.json"))) return {};
  const listed = asObject(readJson(join(root, LIVE_DATA)));
  return {
    "AP-4-19": skills.map(({ where, path, name }) => {
      const { changes } = asObject(listed[`${plugin.name}/${name}`]);
      return {
        where: `${where}/SKILL.md`,
        facts: {
          changes: typeof changes === "string" ? changes : "unlisted",
          blocks: sharedBlocks(readPage(join(path, "SKILL.md")).text).map((block) => block.name),
        },
      };
    }),
  };
}

/** AP-4-13: every copy of each shared block, by its fingerprint, in all plugins. */
function sharedCases(skills: Folder[]): Cases[string] {
  const copies = new Map<string, { files: string[]; prints: string[] }>();
  for (const { where, path } of skills)
    for (const file of filesUnder(path).filter(isPageOfSkill))
      for (const { name, body } of sharedBlocks(readFileSync(join(path, file), "utf8"))) {
        const block = copies.get(name) ?? { files: [], prints: [] };
        block.files.push(`${where}/${file}`);
        block.prints.push(createHash("sha256").update(body).digest("hex").slice(0, 16));
        copies.set(name, block);
      }
  return [...copies].map(([name, { files, prints }]) => ({
    where: `shared block "${name}" in ${files.join(", ")}`,
    facts: { copies: prints },
  }));
}

const isPageOfSkill = (file: string): boolean =>
  file === "SKILL.md" || (file.startsWith("references/") && isMarkdown(file));

// ---------------------------------------------------------------- one command

/** `file` is its path from the plugin's `commands` folder. */
function commandCases(plugin: Folder, file: string): Cases {
  const page = readPage(join(plugin.path, "commands", file));
  const { value, body } = page;
  const at = `${plugin.where}/commands/${file}`;
  const command = posix.basename(file, ".md");
  const skill = readPage(join(plugin.path, "skills", command, "SKILL.md"));
  return {
    "AP-4-15": one(at, { command, skills: foldersIn(join(plugin.path, "skills")) }),
    "AP-4-16": one(at, { command: descriptionOf(page), skill: descriptionOf(skill) }),
    "AP-4-17": one(at, { hint: value("argument-hint") }),
    "AP-4-18": one(at, {
      command,
      named: [...matches(body, /`([^`\s]+)` skill\b/g), ...skillRefs(body).map(skillNameOf)],
      placeholders: matches(body, /(\$[A-Z]+)/g),
    }),
  };
}

// ---------------------------------------------------------------- every skill and command

/** The rules with a proof. */
const PROVED = Array.from({ length: 20 }, (_, i) => `AP-4-${i + 1}`);

export function skillFacts(root: string): Cases {
  const folderOf = (parent: string, name: string): Folder => ({
    where: `${parent}/${name}`,
    path: join(root, parent, name),
    name,
  });
  const plugins = foldersIn(join(root, "plugins")).map((name) => folderOf("plugins", name));
  const skillsOf = ({ where, path }: Folder): Folder[] =>
    foldersIn(join(path, "skills")).map((name) => folderOf(`${where}/skills`, name));
  const skills = plugins.flatMap(skillsOf);
  if (skills.length === 0) throw new UserError("plugins/: no skill folder");
  const cases: Cases = Object.fromEntries(PROVED.map((id) => [id, []]));
  const found = [
    ...skills.flatMap((skill) => [frontmatterCases(skill), fileCases(skill)]),
    { "AP-4-13": sharedCases(skills) },
    ...plugins.map((plugin) => liveDataCases(root, plugin, skillsOf(plugin))),
    ...plugins.flatMap((plugin) =>
      (existsSync(join(plugin.path, "commands")) ? filesUnder(join(plugin.path, "commands")) : [])
        .filter(isMarkdown)
        .map((file) => commandCases(plugin, file)),
    ),
  ];
  for (const [id, list] of found.flatMap((some) => Object.entries(some))) cases[id]!.push(...list);
  return cases;
}
