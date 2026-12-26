// The facts of AP-3, "A plugin" (specs/AP-3.md): what each folder in `plugins/` holds. It decides
// nothing; `specs.ts` gives these to the generated rules.

import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";

import {
  type Facts,
  isRecord,
  UserError,
} from "../plugins/augur-build/skills/spec-proven-design/scripts/spec-rules.ts";
import {
  asList,
  asObject,
  type Cases,
  filesUnder,
  foldersIn,
  type Json,
  namesIn,
  one,
  proseLines,
  readJson,
} from "./facts.ts";
import { hookFiles } from "./rules.ts";

const MARKETPLACE = ".claude-plugin/marketplace.json";
const MANIFEST = ".claude-plugin/plugin.json";
const HOOKS = "hooks/hooks.json";
/** The vendors whose connectors the owner agreed to, for AP-3-16. */
const VENDORS = "specs/vendor-hosts.json";

/** A text as it is; anything else, a number or a list as much as nothing, is no text. */
const asText = (value: unknown): string => (typeof value === "string" ? value : "");

const isTexts = (value: unknown): boolean =>
  Array.isArray(value) && value.every((item) => typeof item === "string");

// ---------------------------------------------------------------- what kind of value a field holds

function commandsKind(value: unknown): string {
  if (value === undefined) return "absent";
  if (typeof value === "string") return "text";
  return isTexts(value) ? "texts" : "other";
}

function hooksKind(value: unknown): string {
  if (value === undefined) return "absent";
  if (Array.isArray(value)) return "list";
  return isRecord(value) ? "object" : "other";
}

// ---------------------------------------------------------------- JSON, however deep

const childrenOf = (value: unknown): [string, unknown][] =>
  typeof value === "object" && value !== null ? Object.entries(value) : [];

const keysIn = (value: unknown): string[] =>
  childrenOf(value).flatMap(([key, inner]) => [key, ...keysIn(inner)]);

const textsIn = (value: unknown): string[] =>
  typeof value === "string" ? [value] : childrenOf(value).flatMap(([, inner]) => textsIn(inner));

// ---------------------------------------------------------------- a README

interface Readme {
  bold: string[];
  links: string[];
  privacy: string[];
}

const HEADING = /^#+\s+(.*?)\s*$/;

/** Every web address in a text, without the mark that ends the sentence around it. */
const addressesIn = (text: string): string[] =>
  (text.match(/https?:\/\/[^\s<>()[\]"'`]+/g) ?? []).map((url) => url.replace(/[.,;:!?*]+$/, ""));

/** Bold texts and headings are read outside code blocks, web addresses everywhere. */
function readReadme(path: string): Readme {
  const text = existsSync(path) ? readFileSync(path, "utf8") : "";
  const prose = proseLines(text);
  const privacy: string[] = [];
  let inPrivacy = false;
  for (const line of prose) {
    const heading = HEADING.exec(line);
    if (heading) inPrivacy = heading[1] === "Privacy";
    if (inPrivacy) privacy.push(...addressesIn(line));
  }
  const bold = [...prose.join("\n").matchAll(/\*\*([^*]+)\*\*/g)].map((match) => String(match[1]));
  return { bold, links: addressesIn(text), privacy };
}

// ---------------------------------------------------------------- one plugin

interface Plugin {
  /** Its folder, from the root, for a report. */
  where: string;
  path: string;
  folder: string;
  tags: string[];
  /** The hosts of the vendors agreed to, the same for every plugin. */
  hosts: string[];
}

type Case = Cases[string];

function manifestCases({ where, path, folder, tags }: Plugin): Cases {
  const file = `${where}/${MANIFEST}`;
  const manifest = asObject(readJson(join(path, MANIFEST)));
  const fields = Object.keys(manifest);
  const text = (field: string) => asText(manifest[field]);
  return {
    "AP-3-1": one(file, { fields }),
    "AP-3-2": one(file, { name: text("name"), folder }),
    "AP-3-3": one(file, { version: text("version") }),
    "AP-3-4": one(file, {
      author: asText(asObject(manifest.author).name),
      homepage: text("homepage"),
      repository: text("repository"),
      license: text("license"),
    }),
    "AP-3-5": one(file, { fields }),
    "AP-3-6": one(file, { commands: commandsKind(manifest.commands) }),
    "AP-3-9": one(file, { tags, description: text("description") }),
    "AP-3-13": one(file, { fields }),
  };
}

function folderCases({ where, path, tags }: Plugin): Cases {
  const files = namesIn(path);
  return {
    "AP-3-7": one(where, { files }),
    "AP-3-8": one(where, { files }),
    "AP-3-10": one(`${where}/README.md`, { tags, bold: readReadme(join(path, "README.md")).bold }),
    "AP-3-11": one(where, { tags, files }),
    "AP-3-12": one(where, { tags, files }),
    "AP-3-24": one(where, { files: namesIn(join(path, ".claude-plugin")) }),
  };
}

function connectorCases({ where, path, hosts }: Plugin): Cases {
  const file = join(path, ".mcp.json");
  if (!existsSync(file)) return {};
  const servers = Object.entries(asObject(asObject(readJson(file)).mcpServers)).map(
    ([key, value]) => ({ key, server: asObject(value), at: `${where}/.mcp.json "${key}"` }),
  );
  const each = (facts: (server: Json, key: string) => Facts): Case =>
    servers.map(({ key, server, at }) => ({ where: at, facts: facts(server, key) }));
  const { links, privacy } = readReadme(join(path, "README.md"));
  const urls = servers.map(({ server }) => asText(server.url));
  return {
    "AP-3-14": each((server) => ({
      fields: Object.keys(server),
      description: asText(server.description),
    })),
    "AP-3-15": each(({ type }) => ({ transport: asText(type) })),
    "AP-3-16": each(({ url }) => ({ url: asText(url), hosts })),
    "AP-3-17": each(({ title }, key) => ({ key, title: asText(title) })),
    "AP-3-18": one(`${where}/README.md`, { urls, links, privacy }),
  };
}

function hookCases({ where, path }: Plugin): Cases {
  if (!existsSync(join(path, HOOKS))) return {};
  const config = asObject(readJson(join(path, HOOKS)));
  const at = `${where}/${HOOKS}`;
  return {
    "AP-3-19": one(at, { hooks: hooksKind(config.hooks), modules: hooksKind(config.modules) }),
    "AP-3-20": one(at, { named: textsIn(config).flatMap(hookFiles), files: filesUnder(path) }),
  };
}

function serverCases({ where, path }: Plugin): Cases {
  const file = join(path, ".lsp.json");
  if (!existsSync(file)) return {};
  const config = readJson(file);
  const found = Object.entries(asObject(config));
  // A file with no server is judged as one server with nothing in it, so it never passes
  const servers: [string, unknown][] = found.length > 0 ? found : [["", {}]];
  const each = (facts: (server: Json) => Facts): Case =>
    servers.map(([name, server]) => ({
      where: `${where}/.lsp.json "${name}"`,
      facts: facts(asObject(server)),
    }));
  return {
    "AP-3-21": each(({ command }) => ({ command: asText(command) })),
    "AP-3-22": each((server) => ({
      extensions: Object.keys(asObject(server.extensionToLanguage)),
    })),
    "AP-3-23": one(`${where}/.lsp.json`, { keys: keysIn(config) }),
  };
}

// ---------------------------------------------------------------- every plugin

/** The rules with a proof. One that no plugin has a case for is still given: there was nothing to check. */
const PROVED = Array.from({ length: 24 }, (_, i) => i + 1);

export function pluginFacts(root: string): Cases {
  const folders = foldersIn(join(root, "plugins"));
  if (folders.length === 0) throw new UserError("plugins/: no plugin folder");
  const entries = asList(asObject(readJson(join(root, MARKETPLACE))).plugins).map(asObject);
  const vendors = asList(readJson(join(root, VENDORS))).map(asObject);
  const hosts = vendors.map(({ host }) => asText(host));
  const cases: Cases = Object.fromEntries(PROVED.map((number) => [`AP-3-${number}`, []]));
  for (const folder of folders) {
    const entry = asObject(entries.find(({ name }) => name === folder));
    const plugin: Plugin = {
      where: `plugins/${folder}`,
      path: join(root, "plugins", folder),
      folder,
      tags: asList(entry.tags).map(asText),
      hosts,
    };
    for (const read of [manifestCases, folderCases, connectorCases, hookCases, serverCases])
      for (const [id, found] of Object.entries(read(plugin))) cases[id]!.push(...found);
  }
  return cases;
}
