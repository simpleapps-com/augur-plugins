// The facts of AP-5, "The wiki and the README" (specs/AP-5.md): what the root README and the wiki's
// pages link, how many rule words each holds, and the wiki's size and settings. It decides nothing;
// `specs.ts` gives these to the generated rules. The wiki is a repo of its own beside this one; with
// none there, as in CI, only the README has facts.

import { existsSync, readdirSync, readFileSync } from "node:fs";
import { join, posix } from "node:path";

import {
  asObject,
  bannedCases,
  blockLengths,
  type Cases,
  filesUnder,
  foldersIn,
  namesIn,
  one,
  proseLines,
  readJson,
  wikiOf,
} from "./facts.ts";

const README = "README.md";
const REPO_URL = "https://github.com/simpleapps-com/augur-plugins";
const RECORD = "specs/rule-words.json";

/** A Markdown link's address, inline or by reference. */
export const ADDRESS = /(?:\]\(\s*|^\s*\[[^\]]+\]:\s*)<?([^)\s>]+)/gm;
/** What is between backticks, in one paragraph: a stray backtick hides no more than that. */
const CODE_SPAN = /(`+)(?:(?!\n\n)[^`])+\1/g;
const WIKI_LINK = /\[\[([^\]]+)\]\]/g;
/** The key words of RFC 2119. */
export const RULE_WORDS = /\b(?:MUST|SHALL|REQUIRED|SHOULD|RECOMMENDED|MAY|OPTIONAL)\b/g;

/** A page: `name` is what a link calls it, `where` its place for a report. */
export interface Page {
  name: string;
  where: string;
  prose: string;
  /** Its text without what is between backticks. */
  said: string;
}

export function pageAt(name: string, where: string, path: string): Page {
  const prose = proseLines(readFileSync(path, "utf8")).join("\n");
  return { name, where, prose, said: prose.replace(CODE_SPAN, "") };
}

/** A path from the repo's root, however it is written: `./specs/`, `/specs`. */
const repoPath = (path: string): string => posix.normalize(path).replace(/^\/|\/$/g, "");

/** Each heading as GitHub names it after the `#`; the second of a name ends in `-1`. */
export function anchorsOf({ prose }: Page): string[] {
  const seen = new Map<string, number>();
  return [...prose.matchAll(/^#{1,6}\s+(.+?)\s*$/gm)].map(([, heading = ""]) => {
    const anchor = heading
      .replace(/\[([^\]]*)\]\([^)]*\)/g, "$1")
      .toLowerCase()
      .replace(/[^\p{L}\p{M}\p{N}_\- ]/gu, "")
      .replaceAll(" ", "-");
    const before = seen.get(anchor) ?? 0;
    seen.set(anchor, before + 1);
    return before === 0 ? anchor : `${anchor}-${before}`;
  });
}

/** Where an address leads: a page (`Mods`, `Mods#layout`), a file of the repo, or neither. */
interface Target {
  page?: string;
  file?: string;
}

/** A full web address: ours when it is of the wiki, or of a file on `main`. */
function webTarget(url: string, at: string): Target {
  if (!url.startsWith(REPO_URL)) return {};
  const [, kind, rest = ""] =
    /^\/(wiki|(?:blob|tree)\/main)(?:\/(.*))?$/.exec(url.slice(REPO_URL.length)) ?? [];
  if (kind === "wiki") return { page: (rest || "Home") + at };
  return kind ? { file: repoPath(rest) } : {};
}

function targetOf(page: Page, address: string): Target {
  const [path = "", heading] = address.split("#");
  const at = heading === undefined ? "" : `#${heading}`;
  if (/^[a-z][a-z+.-]*:/i.test(path)) return webTarget(path, at);
  if (path === "") return { page: page.name + at };
  return page.name === README ? { file: repoPath(path) } : { page: path + at };
}

function linksOf(page: Page) {
  const addresses = [...page.said.matchAll(ADDRESS)].map(([, address = ""]) => address);
  // `[[text|Page]]` or `[[Page]]`, where a page's name may have spaces for its hyphens
  const wiki = [...page.said.matchAll(WIKI_LINK)].map(([, inside = ""]) =>
    inside
      .slice(inside.lastIndexOf("|") + 1)
      .trim()
      .replaceAll(" ", "-"),
  );
  const targets = [...addresses, ...wiki].map((address) => targetOf(page, address));
  return {
    pages: targets.flatMap((target) => target.page ?? []),
    files: targets.flatMap((target) => target.file ?? []),
  };
}

/** The skills that read settings from the wiki, and the page each reads unless its table names one. */
const SETTINGS = {
  "augur-build/skills/code": "Development",
  "augur-build/skills/repo": "Deployment",
  "augur-build/skills/wiki": "Home",
  "simpleapps-work/skills/wip": "Development",
};
/** A row of a skill's table: the key, its page where there is such a column, and its default. */
const SETTING_ROW = /^\| `((?:code|repo|wiki|wip)-[a-z-]+)` \| (?:`([\w-]+)\.md` \| )?(.*?) \|/gm;
/** `<!-- repo-merge: squash -->`: a key has a hyphen, which `shared:help` has not. */
const SETTING = /<!--\s*(\w+(?:-\w+)+)\s*:(.*?)-->/g;

/** Each setting the skills' tables list: its page, a space and its key, and its default. */
function knownSettings(root: string): Map<string, string> {
  const rows = Object.entries(SETTINGS).flatMap(([skill, usual]) => {
    const path = join(root, "plugins", skill, "SKILL.md");
    const text = existsSync(path) ? readFileSync(path, "utf8") : "";
    return [...text.matchAll(SETTING_ROW)].map(
      ([, key = "", page = usual, standard = ""]): [string, string] => [
        `${page} ${key}`,
        standard.replaceAll("`", ""),
      ],
    );
  });
  return new Map(rows);
}

/** The facts of the wiki as a whole: its size, its required pages and its settings. */
function wholeWiki(root: string, wiki: string, pages: Page[]): Cases {
  const known = knownSettings(root);
  const settings = pages.flatMap(({ name, said }) =>
    [...said.matchAll(SETTING)].map(([, key = "", value = ""]) => ({
      name: `${name} ${key}`,
      value: value.trim(),
    })),
  );
  // As the `wiki` skill reads them: the first of two, and the default when there is none
  const valueOf = (name: string): string =>
    settings.find((setting) => setting.name === name)?.value ?? known.get(name) ?? "";
  const usual = Number(known.get("Home wiki-token-budget") ?? 0);
  const asked = valueOf("Home wiki-token-budget");
  const budget = /^\d+$/.test(asked) ? Number(asked) : usual;
  const named = valueOf("Home wiki-required-pages").split(",");
  const required = named.map((name) => name.trim()).filter((name) => name !== "none");
  const words = pages.flatMap(({ where }) =>
    readFileSync(join(wiki, "..", where), "utf8")
      .split(/\s+/)
      .filter(Boolean),
  );
  const names = settings.map(({ name }) => name);
  return {
    "AP-5-5": one("wiki", { words: words.length, budget }),
    "AP-5-6": one("wiki/Home.md", {
      budget,
      usual,
      reason: settings.find(({ name }) => name === "Home wiki-token-budget-reason")?.value ?? "",
    }),
    "AP-5-7": one("wiki", {
      required: ["Home", "_Sidebar", ...required],
      names: pages.map(({ name }) => name),
    }),
    "AP-5-8": one("wiki", { settings: names, known: [...known.keys()] }),
    "AP-5-9": one("wiki", { settings: names }),
  };
}

const NO_WIKI: Cases = {
  "AP-5-5": [],
  "AP-5-6": [],
  "AP-5-7": [],
  "AP-5-8": [],
  "AP-5-9": [],
};

/** Every file and folder of the repo, but what is installed or git's own. */
function treeOf(root: string): Set<string> {
  const folders = foldersIn(root).filter((name) => name !== "node_modules" && name !== ".git");
  const files = folders.flatMap((name) => filesUnder(join(root, name)).map((f) => `${name}/${f}`));
  const above = (path: string): string[] => {
    const parts = path.split("/");
    return parts.map((_, i) => parts.slice(0, i + 1).join("/"));
  };
  return new Set([...namesIn(root), ...files.flatMap(above)]);
}

export function pageFacts(root: string): Cases {
  const wiki = wikiOf(root);
  const hasWiki = existsSync(wiki);
  const wikiPages = (hasWiki ? readdirSync(wiki) : [])
    .filter((file) => file.endsWith(".md"))
    .map((file) => pageAt(file.slice(0, -".md".length), `wiki/${file}`, join(wiki, file)));
  const readme = join(root, README);
  const pages = [...(existsSync(readme) ? [pageAt(README, README, readme)] : []), ...wikiPages];

  const tree = treeOf(root);
  const targets = pages.flatMap((page) => [
    page.name,
    ...anchorsOf(page).map((anchor) => `${page.name}#${anchor}`),
  ]);
  const recorded = asObject(readJson(join(root, RECORD)));
  /** The pages that a list has to link, and those it links. A page need not link itself. */
  const listOf = (list: string) => ({
    where: `wiki/${list}.md`,
    facts: {
      pages: wikiPages
        .map(({ name }) => name)
        .filter((name) => !name.startsWith("_") && name !== list),
      listed: wikiPages.filter(({ name }) => name === list).flatMap((page) => linksOf(page).pages),
    },
  });
  return {
    "AP-5-1": pages.map((page) => {
      const { pages: toPages, files } = linksOf(page);
      // With no wiki to look in, only the README's links to itself and to files can be judged
      const judged = toPages.filter((target) => hasWiki || target.startsWith(README));
      const linked = [...new Set([...judged, ...files])];
      const there = linked.filter((target) => targets.includes(target) || tree.has(target));
      return { where: page.where, facts: { linked, there } };
    }),
    "AP-5-2": hasWiki ? ["_Sidebar", "Home"].map(listOf) : [],
    "AP-5-3": pages.map(({ where, said }) => ({
      where,
      facts: {
        words: [...said.matchAll(RULE_WORDS)].length,
        recorded: Number(recorded[where] ?? 0),
      },
    })),
    "AP-5-4": bannedCases(
      root,
      wikiPages.map(({ where }) => ({ where, path: join(wiki, "..", where) })),
    ),
    "AP-5-12": wikiPages.flatMap(({ where }) =>
      blockLengths(readFileSync(join(wiki, "..", where), "utf8")).map((lines, i) => ({
        where: `${where}, code block ${i + 1}`,
        facts: { lines },
      })),
    ),
    ...(hasWiki ? wholeWiki(root, wiki, wikiPages) : NO_WIKI),
  };
}
