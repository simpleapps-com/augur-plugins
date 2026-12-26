// The index of a folder of specs, in the folder's index.json or index.yaml. Whether it matches its specs is
// SPD-1-33's to say; this file builds the entries, and reads and writes them.
import { existsSync, readdirSync, readFileSync, writeFileSync } from "node:fs";
import { basename, dirname, join, relative } from "node:path";

import { readSpec, type Spec, spd1 } from "./spec-file.ts";
import { repoFiles } from "./spec-git.ts";
import { isRecord, UserError } from "./spec-rules.ts";

/** One spec of the folder. */
interface Listed {
  id: string;
  title: string;
  file: string;
  status: string;
  version: string;
  dependsOn: string[];
  neededBy: string[];
}

/** One set of specs directly under the folder's: its first spec, and the index that lists it. */
interface Below {
  id: string;
  title: string;
  index: string;
}

interface Index {
  specs: Listed[];
  below: Below[];
}

const isSpecFile = (file: string): boolean =>
  file.endsWith(".md") && spd1.call("IsSpecId", basename(file, ".md")) === true;

/** The specs of a folder, by the ids its files are named by, in order. */
export function specsIn(folder: string): Spec[] {
  if (!existsSync(folder)) throw new UserError(`${folder}: no such folder`);
  return readdirSync(folder)
    .filter(isSpecFile)
    .sort(byNumber)
    .map((file) => readSpec(join(folder, file)));
}

const byNumber = (a: string, b: string): number => a.localeCompare(b, "en", { numeric: true });

/** Every spec of the git repo the folder is in, or the folder's own outside one. */
function specsAround(folder: string, own: Spec[]): Spec[] {
  const files = repoFiles(folder, ".md");
  if (files === undefined) return own;
  return files.filter(isSpecFile).map((file) => readSpec(join(folder, file)));
}

/** The specs of the repo that are directly under one of the folder's, and are not in it. */
function specsBelow(specs: Spec[], around: Spec[]): Spec[] {
  const own = new Set(specs.map((s) => s.id));
  const direct = specs
    .filter((s) => !isMethod(s))
    .flatMap((above) => {
      const under = around.filter((s) => spd1.call("Under", s.id, above.id));
      const ids = spd1.texts(under.map((s) => s.id));
      return under.filter((s) => spd1.call("DirectlyUnder", s.id, above.id, ids));
    });
  return [...new Set(direct)].filter((s) => !own.has(s.id)).sort((a, b) => byNumber(a.id, b.id));
}

/** The folders whose indexes list a spec: its own, and those of the specs directly above it. */
export function foldersListing(spec: Spec): string[] {
  const folder = dirname(spec.path);
  const around = specsAround(folder, []);
  const above = around.filter((s) => !isMethod(s) && specsBelow([s], around).some(sameId(spec)));
  return [...new Set([folder, ...above.map((s) => dirname(s.path))])];
}

const sameId =
  (spec: Spec) =>
  (other: Spec): boolean =>
    other.id === spec.id;

/** An SPD spec's folder is copied from repo to repo, so its index names no spec outside it. */
const isMethod = (spec: Spec): boolean => spec.id.startsWith("SPD-");

/** One entry for each set of specs below: its first spec in a folder, and the index there. */
function setsBelow(folder: string, below: Spec[]): Below[] {
  const firsts = new Map<string, Spec>();
  for (const spec of below) {
    const set = JSON.stringify([dirname(spec.path), spd1.call("PrefixOf", spec.id)]);
    if (!firsts.has(set)) firsts.set(set, spec);
  }
  return [...firsts.values()].map(({ id, title, path }) => ({
    id,
    title,
    index: relative(folder, join(dirname(path), indexFile(dirname(path)))).replaceAll("\\", "/"),
  }));
}

/** The index as the specs are now: the folder's own, then the sets directly under them. */
function indexOf(folder: string): Index {
  const specs = specsIn(folder);
  const around = specsAround(folder, specs);
  const listed = (spec: Spec): Listed => {
    const neededBy = (isMethod(spec) ? specs : around)
      .filter((s) => s.dependsOn.some((d) => d.id === spec.id))
      .map((s) => s.id);
    return {
      id: spec.id,
      title: spec.title,
      file: spec.fileName,
      status: spec.status,
      version: spec.version,
      dependsOn: spec.dependsOn.map((d) => d.id),
      neededBy: [...new Set(neededBy)].sort(byNumber),
    };
  };
  return { specs: specs.map(listed), below: setsBelow(folder, specsBelow(specs, around)) };
}

/** JSON: each entry as one text, so that how the file is laid out makes no difference. */
const jsonEntries = ({ specs, below }: { specs: unknown[]; below: unknown[] }): string[] =>
  [...specs, ...below].map((entry) => JSON.stringify(entry));

/** The entries a JSON index has; undefined for a text that is no index. */
function readJson(text: string): string[] | undefined {
  try {
    const value: unknown = JSON.parse(text);
    if (isRecord(value) && Array.isArray(value.specs) && Array.isArray(value.below))
      return jsonEntries({ specs: value.specs, below: value.below });
  } catch {
    // No JSON is no index, as for any other file
  }
  return undefined;
}

const YAML_MARK = "# Generated by spec-proven index; do not edit or format.";

/** YAML, a line each. A JSON text or list of texts is one in YAML too, so none needs other quotes. */
function yamlLines({ specs, below }: Index): string[] {
  const section = (name: string, entries: object[]): string[] => [
    entries.length > 0 ? `${name}:` : `${name}: []`,
    ...entries.flatMap((entry) =>
      Object.entries(entry).map(
        ([key, value], i) => `${i === 0 ? "  - " : "    "}${key}: ${JSON.stringify(value)}`,
      ),
    ),
  ];
  return [YAML_MARK, ...section("specs", specs), ...section("below", below)];
}

/** How an index is written in each format, and read back as what is compared. */
interface Format {
  file: string;
  entries: (index: Index) => string[];
  write: (index: Index) => string;
  read: (text: string) => string[] | undefined;
}

const JSON_FORMAT: Format = {
  file: "index.json",
  entries: jsonEntries,
  write: (index) => `${JSON.stringify(index, null, 2)}\n`,
  read: readJson,
};

const YAML_FORMAT: Format = {
  file: "index.yaml",
  entries: yamlLines,
  write: (index) => `${yamlLines(index).join("\n")}\n`,
  read: (text) => {
    const lines = text.trimEnd().split(/\r?\n/);
    return lines[0] === YAML_MARK ? lines : undefined;
  },
};

const FORMATS: Record<string, Format> = { json: JSON_FORMAT, yaml: YAML_FORMAT };

/** The format of the folder's index: the file that is there, or JSON. */
function formatOf(folder: string): Format {
  const there = Object.values(FORMATS).filter(({ file }) => existsSync(join(folder, file)));
  if (there.length > 1)
    throw new UserError(
      `${folder} has two indexes, ${there.map((f) => f.file).join(" and ")}: remove one`,
    );
  return there[0] ?? JSON_FORMAT;
}

export const indexFile = (folder: string): string => formatOf(folder).file;

export const currentIndex = (folder: string): string[] => formatOf(folder).entries(indexOf(folder));

function readIndex(path: string, format: Format): string[] | undefined {
  return existsSync(path) ? format.read(readFileSync(path, "utf8")) : undefined;
}

/** The index as its file has it; empty when there is none. */
export function writtenIndex(folder: string): string[] {
  const format = formatOf(folder);
  return readIndex(join(folder, format.file), format) ?? [];
}

/** The format asked for by name, or the one the folder has. */
function formatFor(folder: string, name: string | undefined): Format {
  if (name === undefined) return formatOf(folder);
  const format = Object.hasOwn(FORMATS, name) ? FORMATS[name] : undefined;
  if (!format) throw new UserError(`--format is ${Object.keys(FORMATS).join(" or ")}, not ${name}`);
  const other = Object.values(FORMATS).find(
    (f) => f !== format && existsSync(join(folder, f.file)),
  );
  if (other) throw new UserError(`${folder} has ${other.file}: remove it to use ${format.file}`);
  return format;
}

interface Written {
  path: string;
  stale: boolean;
}

/** `index`: writes the folder's index; with `check`, only says whether it is out of date. */
export function writeIndex(folder: string, check: boolean, name?: string): Written {
  const index = indexOf(folder);
  const format = formatFor(folder, name);
  const path = join(folder, format.file);
  const written = readIndex(path, format);
  const stale = written?.join("\n") !== format.entries(index).join("\n");
  if (check || !stale) return { path, stale };
  if (!written && existsSync(path))
    throw new UserError(`${path} is not an index of specs: move or remove it, then run this again`);
  writeFileSync(path, format.write(index));
  return { path, stale };
}
