// The facts of AP-2, "The marketplace" (specs/AP-2.md): what `.claude-plugin/marketplace.json` and
// the plugin folders hold. It decides nothing; `specs.ts` gives these to the generated rules.

import { readdirSync } from "node:fs";
import { join } from "node:path";

import {
  type Facts,
  isRecord,
  UserError,
} from "../plugins/augur-build/skills/spec-proven-design/scripts/spec-rules.ts";
import { asList, asObject, type Cases, foldersIn, readJson } from "./facts.ts";

const FILE = ".claude-plugin/marketplace.json";

/** A text as it is, nothing as an empty one, and anything else as its JSON. */
const asText = (value: unknown): string =>
  typeof value === "string" ? value : (JSON.stringify(value) ?? "");

const fieldsOf = (path: string): string[] => Object.keys(asObject(readJson(path)));

export function marketplaceFacts(root: string): Cases {
  const file = readJson(join(root, FILE));
  if (!isRecord(file)) throw new UserError(`${FILE}: missing, or not a JSON object`);

  const plugins = join(root, "plugins");
  const folders = foldersIn(plugins);
  const entries = asList(file.plugins).map((value, i) => {
    const entry = asObject(value);
    const name = asText(entry.name);
    return { entry, name, where: `${FILE} plugins[${i}] (${name})` };
  });
  const installed = entries.filter(({ name }) => folders.includes(name));

  const fields = Object.keys(file);
  const one = (facts: Facts) => [{ where: FILE, facts }];
  return {
    "AP-2-1": one({ fields }),
    "AP-2-2": one({ name: asText(file.name) }),
    "AP-2-3": one({ fields: Object.keys(asObject(file.owner)) }),
    "AP-2-4": one({ fields }),
    "AP-2-5": entries.map(({ where, entry }) => ({ where, facts: { fields: Object.keys(entry) } })),
    "AP-2-6": entries.map(({ where, entry, name }) => ({
      where,
      facts: { name, source: asText(entry.source) },
    })),
    "AP-2-7": one({ listed: entries.map(({ name }) => name), folders }),
    "AP-2-8": entries.map(({ where, entry }) => ({
      where,
      facts: { category: asText(entry.category) },
    })),
    "AP-2-9": installed.map(({ where, entry, name }) => ({
      where,
      facts: {
        tags: asList(entry.tags).map(asText),
        files: readdirSync(join(plugins, name)),
        fields: fieldsOf(join(plugins, name, ".claude-plugin/plugin.json")),
        hooks: fieldsOf(join(plugins, name, "hooks/hooks.json")),
      },
    })),
  };
}
