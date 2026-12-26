// The facts of AP-6, "The agent's instructions" (specs/AP-6.md): what `CLAUDE.md` and each file of
// `.claude/rules/` holds, beside the `rules` skill's cores and the wiki's pages. It decides nothing;
// `specs.ts` gives these to the generated rules.

import { createHash } from "node:crypto";
import { existsSync, readFileSync } from "node:fs";
import { basename, dirname, join, relative } from "node:path";

import { bannedCases, type Cases, filesUnder, namesIn, one, wikiOf } from "./facts.ts";
import { ADDRESS, anchorsOf, type Page, pageAt, RULE_WORDS } from "./page-facts.ts";
import { frontmatterEnd, frontmatterFields, sharedBlocks } from "./rules.ts";

const RULES = ".claude/rules";
const LESSONS = `${RULES}/lessons.md`;
const SKILL = "plugins/augur-build/skills/rules";
/** The core that a project may leave out. */
const OPTIONAL = "tldr-last";

const textAt = (path: string): string => (existsSync(path) ? readFileSync(path, "utf8") : "");

const wordCount = (text: string): number => text.split(/\s+/).filter(Boolean).length;

/** The text between a core's marks; "" without both. */
function coreIn(text: string, name: string): string {
  const open = `<!-- core:${name} -->`;
  const start = text.indexOf(open);
  const end = text.indexOf(`<!-- /core:${name} -->`);
  return start < 0 || end < start ? "" : text.slice(start + open.length, end).trim();
}

const print = (text: string): string =>
  createHash("sha256").update(text).digest("hex").slice(0, 16);

/** The names of the Markdown files among `files`, without `.md`. */
const markdownOf = (files: string[]): string[] =>
  files.filter((file) => file.endsWith(".md")).map((file) => file.slice(0, -3));

/** Each relative link: the file it leads to, and the heading. */
function linksOf({ said }: Page, path: string): { file: string; heading: string | undefined }[] {
  return [...said.matchAll(ADDRESS)]
    .map(([, address = ""]) => address.split("#"))
    .filter(([target = ""]) => target !== "" && !/^[a-z][a-z+.-]*:/i.test(target))
    .map(([target = "", heading]) => ({ file: join(dirname(path), target), heading }));
}

function isThere({ file, heading }: { file: string; heading: string | undefined }): boolean {
  // By the folder's list, since some systems find a file whatever its capitals
  if (!namesIn(dirname(file)).includes(basename(file))) return false;
  return heading === undefined || anchorsOf(pageAt("", "", file)).includes(heading);
}

/** The patterns of `paths`: a list, or one text with commas. */
function patternsOf(front: string): string[] {
  const [, inline = "", list = ""] = /^paths:[ \t]*(.*)\n?((?:[ \t]*- .*\n?)*)/m.exec(front) ?? [];
  return [...inline.split(","), ...list.split("\n").map((line) => line.replace(/^\s*- /, ""))]
    .map((pattern) => pattern.trim().replaceAll(/^["']|["']$/g, ""))
    .filter((pattern) => pattern !== "");
}

function coreCases(root: string): Cases[string] {
  const safeguard = sharedBlocks(textAt(join(root, SKILL, "SKILL.md")))
    .filter(({ name }) => name === "git-safeguard")
    .map(({ body }) => body.trim())
    .join("\n");
  const core = join(SKILL, "references/core");
  return markdownOf(namesIn(join(root, core)))
    .filter((name) => name !== OPTIONAL || existsSync(join(root, RULES, `${name}.md`)))
    .map((name) => {
      const given = coreIn(textAt(join(root, core, `${name}.md`)), name);
      const copy = coreIn(textAt(join(root, RULES, `${name}.md`)), name);
      return {
        where: `${RULES}/${name}.md`,
        facts: {
          // No copy matches no core, an empty one included
          copy: copy === "" ? "" : print(copy),
          core: print(given.replace("[git safeguard]", () => safeguard)),
        },
      };
    });
}

/** Each line of a page that has words of a kind, beside those words. */
const linesWith = (
  where: string,
  text: string,
  wordsOf: (line: string) => string[],
): Cases[string] =>
  text
    .split("\n")
    .map((line) => ({ where: `${where}: "${line.slice(0, 60)}"`, facts: { words: wordsOf(line) } }))
    .filter(({ facts }) => facts.words.length > 0);

/** The words with a digit or a slash, without the marks around them, or the `v` of a version. */
const dataWords = (line: string): string[] =>
  line
    .split(/[\s`"'()<>[\],;:]+/)
    .map((word) => word.replace(/^v(?=\d)|[.!?*]+$/g, ""))
    .filter((word) => /[\d/]/.test(word));

/** A line's words, and each two that stand together, in small letters. */
function phrasesOf(line: string): string[] {
  const words = line.toLowerCase().match(/[a-z]+/g) ?? [];
  return [...words, ...words.slice(1).map((word, i) => `${words[i]} ${word}`)];
}

export function instructionFacts(root: string): Cases {
  const wiki = wikiOf(root);
  const hasWiki = existsSync(wiki);
  const pageOf = (where: string) => ({ where, page: pageAt("", where, join(root, where)) });
  const main = ["CLAUDE.md", ".claude/CLAUDE.md"]
    .filter((file) => existsSync(join(root, file)))
    .map(pageOf);
  // Claude Code loads the rules in subfolders too
  const folder = join(root, RULES);
  const names = markdownOf(existsSync(folder) ? filesUnder(folder) : []);
  const rules = names.map((name) => pageOf(`${RULES}/${name}.md`));
  const linked = ({ where, page }: ReturnType<typeof pageOf>) =>
    linksOf(page, join(root, where)).filter(({ file }) => hasWiki || dirname(file) !== wiki);
  const each = rules.map(({ where }) => {
    const text = textAt(join(root, where));
    // -1 when there is no front matter
    const end = Math.max(frontmatterEnd(text), 0);
    return { where, text, front: text.slice(0, end), body: text.slice(end).replace(/^\n---/, "") };
  });
  return {
    "AP-6-1": main.map(({ where }) => ({
      where,
      facts: { lines: textAt(join(root, where)).trimEnd().split("\n").length },
    })),
    "AP-6-2": one("CLAUDE.md", {
      linked: main
        .flatMap(({ where, page }) => linksOf(page, join(root, where)))
        .filter(({ file }) => dirname(file) === wiki)
        .map(({ file }) => basename(file, ".md")),
    }),
    "AP-6-3": [...main, ...rules].map((file) => {
      const named = linked(file).map((link) => ({
        name: relative(join(root, ".."), link.file) + (link.heading ? `#${link.heading}` : ""),
        link,
      }));
      return {
        where: file.where,
        facts: {
          linked: named.map(({ name }) => name),
          there: named.filter(({ link }) => isThere(link)).map(({ name }) => name),
        },
      };
    }),
    "AP-6-4": coreCases(root),
    "AP-6-5": one(RULES, { rules: names }),
    "AP-6-6": each.map(({ where, text }) => ({
      where,
      facts: { fields: frontmatterFields(text).map(({ key }) => key) },
    })),
    "AP-6-7": each.map(({ where, front }) => ({ where, facts: { patterns: patternsOf(front) } })),
    "AP-6-8": each
      .filter(({ where, text }) => where !== LESSONS && !text.includes("<!-- core:"))
      .map(({ where, body }) => ({ where, facts: { words: wordCount(body) } })),
    "AP-6-9": one("CLAUDE.md", {
      agents: ["AGENTS.md", ".claude/AGENTS.md"].some((file) => existsSync(join(root, file))),
      imported: main.some(({ page }) => /(?:^|\s)@\S*AGENTS\.md\b/m.test(page.said)),
    }),
    "AP-6-12": [...main, ...rules].flatMap(({ where, page }) =>
      linesWith(where, page.prose, dataWords),
    ),
    "AP-6-13": bannedCases(
      root,
      [...main, ...rules].map(({ where }) => ({ where, path: join(root, where) })),
    ),
    "AP-6-17": [...main, ...rules].flatMap(({ where, page }) =>
      linesWith(where, page.said, phrasesOf),
    ),
    "AP-6-14": textAt(join(root, LESSONS))
      .split("\n")
      .map((text, i) => ({ text, where: `${LESSONS}:${i + 1}` }))
      .filter(({ text }) => text.startsWith("- "))
      .map(({ text, where }) => ({
        where,
        facts: {
          rules: [...text.matchAll(RULE_WORDS)].length,
          whys: [...text.matchAll(/\bWhy: /g)].length,
          dates: [...text.matchAll(/\(\d{4}-\d{2}-\d{2}[,)]/g)].length,
        },
      })),
  };
}
