// AP-2's facts, judged by its generated rules: this repo's marketplace meets every rule, and a copy
// broken once for each rule fails that rule. `specs.test.ts` runs the same through `check`.
import assert from "node:assert/strict";
import {
  cpSync,
  existsSync,
  mkdirSync,
  mkdtempSync,
  readFileSync,
  rmSync,
  writeFileSync,
} from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { after, test } from "node:test";
import { fileURLToPath } from "node:url";

import { checkFacts } from "../plugins/augur-build/skills/spec-proven-design/scripts/spec-check.ts";
import { readSpec } from "../plugins/augur-build/skills/spec-proven-design/scripts/spec-file.ts";
import { Rules } from "../plugins/augur-build/skills/spec-proven-design/scripts/spec-rules.ts";
import { marketplaceFacts } from "./marketplace-facts.ts";

const REPO = fileURLToPath(new URL("..", import.meta.url));
const FILE = ".claude-plugin/marketplace.json";
const AP2 = readSpec(join(REPO, "specs/AP-2.md"));
const RULES = new Rules(join(REPO, "specs/ap2.cjs"));

interface Marketplace {
  [field: string]: unknown;
  owner: Record<string, unknown>;
  plugins: Record<string, unknown>[];
}

const tmp = mkdtempSync(join(tmpdir(), "marketplace-test-"));
after(() => rmSync(tmp, { recursive: true, force: true }));

let copies = 0;

function judge(root: string): { blocked: boolean; output: string } {
  const { blocked, lines } = checkFacts(AP2, RULES, marketplaceFacts(root), true);
  return { blocked, output: lines.join("\n") };
}

/** The verdict on a copy of this repo's marketplace that `change` has changed. */
function changed(change: (file: Marketplace, root: string) => void) {
  const root = join(tmp, String(++copies));
  const file = JSON.parse(readFileSync(join(REPO, FILE), "utf8")) as Marketplace;
  for (const { name } of file.plugins)
    for (const part of [".claude-plugin/plugin.json", "hooks/hooks.json", ".lsp.json"]) {
      const from = join(REPO, "plugins", String(name), part);
      if (existsSync(from)) cpSync(from, join(root, "plugins", String(name), part));
    }
  change(file, root);
  mkdirSync(join(root, ".claude-plugin"), { recursive: true });
  writeFileSync(join(root, FILE), JSON.stringify(file));
  return judge(root);
}

function fails(change: (file: Marketplace, root: string) => void, ...ids: string[]): void {
  const { blocked, output } = changed(change);
  for (const id of ids) assert.match(output, new RegExp(`blocks: ${id} `));
  assert.equal(blocked, true);
}

const MEETS_ALL = `AP-2 ${AP2.version}: ok`;

test("this repo's marketplace meets every rule, and so does the copy", () => {
  assert.equal(judge(REPO).output, MEETS_ALL);
  assert.equal(changed(() => {}).output, MEETS_ALL);
});

test("a marketplace broken once for each MUST fails that rule", () => {
  fails((file) => delete file.description, "AP-2-1");
  fails((file) => (file.name = "augur-plugins"), "AP-2-2");
  fails((file) => delete file.owner.email, "AP-2-3");
  fails((file) => Object.assign(file, { owner: "SimpleApps" }), "AP-2-3");
  fails((file) => (file.version = "2026.12.1"), "AP-2-4");
  fails(({ plugins: [first] }) => (first!.version = "2026.12.1"), "AP-2-5");
  fails(({ plugins: [first] }) => (first!.engines = {}), "AP-2-5");
  fails(({ plugins: [first] }) => (first!.source = "./elsewhere"), "AP-2-6");
  fails(({ plugins: [first] }) => (first!.source = { source: "github" }), "AP-2-6");
  fails(({ plugins: [first] }) => delete first!.source, "AP-2-6");
  fails(({ plugins }) => plugins.push({ name: "ghost", source: "./plugins/ghost" }), "AP-2-7");
  fails(({ plugins }) => plugins.pop(), "AP-2-7");
  fails((_, root) => mkdirSync(join(root, "plugins/unlisted")), "AP-2-7");
  fails((_, root) => rmSync(join(root, "plugins"), { recursive: true }), "AP-2-7");
});

test("AP-2-9: a mod and a language server need the tag; ordinary hooks leave it to a person", () => {
  const untag = (plugin: string) => (file: Marketplace) => {
    const entry = file.plugins.find(({ name }) => name === plugin);
    assert.ok(entry, `${plugin} is listed`);
    delete entry.tags;
  };
  fails(untag("simpleapps-statusline"), "AP-2-9");
  fails(untag("simpleapps-work-pane"), "AP-2-9");
  fails(untag("augur-php-lsp"), "AP-2-9");
  assert.equal(changed(untag("simpleapps-worktrees")).output, MEETS_ALL);
});

test("AP-2-8: a category of our own is mentioned with --verbose, and does not block", () => {
  const { blocked, output } = changed(({ plugins: [first] }) => (first!.category = "erp"));
  assert.equal(blocked, false);
  assert.match(output, /quiet: AP-2-8 /);
});

test("a marketplace with no list, or an entry that is no object, is judged and not a crash", () => {
  fails((file) => delete (file as Record<string, unknown>).plugins, "AP-2-1", "AP-2-7");
  fails((file) => Object.assign(file, { plugins: ["augur-api"] }), "AP-2-6", "AP-2-7");
});

test("a plugin.json that cannot be read has no fields; a file in plugins/ is no plugin", () => {
  const { output } = changed((_, root) => {
    writeFileSync(join(root, "plugins/augur-api/.claude-plugin/plugin.json"), "{ not json");
    writeFileSync(join(root, "plugins/notes.txt"), "a file");
  });
  assert.equal(output, MEETS_ALL);
});

test("no marketplace file is an error, never a pass", () => {
  assert.throws(() => marketplaceFacts(join(tmp, "none")), /missing, or not a JSON object/);
});
