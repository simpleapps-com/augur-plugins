// AP-3's facts, judged by its generated rules: this repo's plugins meet every rule, and a copy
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
import { dirname, join } from "node:path";
import { after, test } from "node:test";
import { fileURLToPath } from "node:url";

import { checkFacts } from "../plugins/augur-build/skills/spec-proven-design/scripts/spec-check.ts";
import { readSpec } from "../plugins/augur-build/skills/spec-proven-design/scripts/spec-file.ts";
import { Rules } from "../plugins/augur-build/skills/spec-proven-design/scripts/spec-rules.ts";
import { pluginFacts } from "./plugin-facts.ts";

const REPO = fileURLToPath(new URL("..", import.meta.url));
const AP3 = readSpec(join(REPO, "specs/AP-3.md"));
const RULES = new Rules(join(REPO, "specs/ap3.cjs"));
const MEETS_ALL = `AP-3 ${AP3.version}: ok`;

const MANIFEST = ".claude-plugin/plugin.json";
/** One plugin of each kind: a connector, hooks, a mod and a language server. */
const COPIED = ["augur-api", "simpleapps-worktrees", "simpleapps-statusline", "augur-php-lsp"];
const PARTS = [
  MANIFEST,
  ".claude-plugin/icon.png",
  ".mcp.json",
  ".lsp.json",
  "README.md",
  "hooks/hooks.json",
  "scripts/worktree.ts",
];

type Json = Record<string, unknown>;

/** A value inside a JSON file that has to be an object. */
function object(value: unknown): Json {
  assert.ok(typeof value === "object" && value !== null, "an object");
  return value as Json;
}

const tmp = mkdtempSync(join(tmpdir(), "plugin-test-"));
after(() => rmSync(tmp, { recursive: true, force: true }));

function judge(root: string): { blocked: boolean; output: string } {
  const { blocked, lines } = checkFacts(AP3, RULES, pluginFacts(root), true);
  return { blocked, output: lines.join("\n") };
}

let copies = 0;

/** A copy of four of this repo's plugins, and what a test changes in it. */
class Copy {
  readonly root = join(tmp, String(++copies));

  constructor() {
    cpSync(join(REPO, ".claude-plugin"), join(this.root, ".claude-plugin"), { recursive: true });
    for (const plugin of COPIED)
      for (const part of PARTS) {
        const from = join(REPO, "plugins", plugin, part);
        if (existsSync(from)) cpSync(from, this.path(plugin, part));
      }
  }

  path(plugin: string, file: string): string {
    return join(this.root, "plugins", plugin, file);
  }

  write(plugin: string, file: string, text: string): void {
    mkdirSync(dirname(this.path(plugin, file)), { recursive: true });
    writeFileSync(this.path(plugin, file), text);
  }

  remove(plugin: string, file: string): void {
    rmSync(this.path(plugin, file), { recursive: true });
  }

  text(plugin: string, file: string, change: (text: string) => string): void {
    const before = readFileSync(this.path(plugin, file), "utf8");
    const now = change(before);
    assert.notEqual(now, before, "the change changes something");
    this.write(plugin, file, now);
  }

  json(plugin: string, file: string, change: (json: Json) => void): void {
    this.text(plugin, file, (text) => {
      const json = JSON.parse(text) as Json;
      change(json);
      return JSON.stringify(json);
    });
  }

  manifest(change: (json: Json) => void, plugin = "augur-api"): void {
    this.json(plugin, MANIFEST, change);
  }

  connector(change: (server: Json, servers: Json) => void): void {
    this.json("augur-api", ".mcp.json", ({ mcpServers }) => {
      const servers = object(mcpServers);
      change(object(servers["Augur API"]), servers);
    });
  }

  server(change: (server: Json) => void): void {
    this.json("augur-php-lsp", ".lsp.json", ({ intelephense }) => change(object(intelephense)));
  }
}

function changed(change: (copy: Copy) => void) {
  const copy = new Copy();
  change(copy);
  return judge(copy.root);
}

function fails(id: string, change: (copy: Copy) => void): void {
  const { blocked, output } = changed(change);
  assert.match(output, new RegExp(`blocks: ${id} `));
  assert.equal(blocked, true);
}

const passes = (change: (copy: Copy) => void) => assert.equal(changed(change).output, MEETS_ALL);

test("this repo's plugins meet every rule, and so does the copy", () => {
  assert.equal(judge(REPO).output, MEETS_ALL);
  passes(() => {});
});

test("plugin.json: fields, name, version, publisher, and what it must not hold", () => {
  fails("AP-3-1", (copy) => copy.manifest((json) => delete json.keywords));
  fails("AP-3-1", (copy) => copy.remove("augur-api", MANIFEST));
  fails("AP-3-1", (copy) => copy.remove("augur-api", ".claude-plugin"));
  fails("AP-3-1", (copy) => copy.write("augur-api", MANIFEST, "{ not json"));
  fails("AP-3-2", (copy) => copy.manifest((json) => (json.name = "augur-apis")));
  fails("AP-3-3", (copy) => copy.manifest((json) => (json.version = "2026.01.1")));
  fails("AP-3-3", (copy) => copy.manifest((json) => (json.version = 2026)));
  fails("AP-3-4", (copy) => copy.manifest((json) => (object(json.author).name = "Someone")));
  fails("AP-3-4", (copy) => copy.manifest((json) => (json.author = "SimpleApps")));
  fails("AP-3-4", (copy) => copy.manifest((json) => (json.homepage = "https://example.com")));
  fails("AP-3-4", (copy) => copy.manifest((json) => (json.repository = "")));
  fails("AP-3-4", (copy) => copy.manifest((json) => (json.license = "Apache-2.0")));
  fails("AP-3-5", (copy) => copy.manifest((json) => (json.privacyPolicyUrl = "https://a.example")));
  fails("AP-3-6", (copy) => copy.manifest((json) => (json.commands = { a: {} })));
  fails("AP-3-6", (copy) => copy.manifest((json) => (json.commands = ["./a.md", 1])));
  for (const field of ["mcpServers", "hooks", "lspServers"])
    fails("AP-3-13", (copy) => copy.manifest((json) => (json[field] = {})));
  passes((copy) => copy.manifest((json) => (json.commands = "./commands")));
  passes((copy) => copy.manifest((json) => (json.commands = ["./a.md", "./b.md"])));
});

test("the folder: no bin, a README, and an icon that is mentioned and does not block", () => {
  fails("AP-3-7", (copy) => copy.write("augur-api", "bin/run", ""));
  fails("AP-3-7", (copy) => copy.write("simpleapps-worktrees", "bin/run", ""));
  fails("AP-3-8", (copy) => copy.remove("augur-api", "README.md"));
  const { blocked, output } = changed((copy) =>
    copy.remove("augur-api", ".claude-plugin/icon.png"),
  );
  assert.equal(blocked, false);
  assert.match(output, /AP-3-24 /);
});

test("Claude Code only: said in the description and the README, and nothing else inside", () => {
  const drop = (text: string) => text.replace("Claude Code only.", "");
  const manifest = ({ description }: Json) => ({ description: drop(String(description)) });
  fails("AP-3-9", (copy) =>
    copy.manifest((json) => Object.assign(json, manifest(json)), "simpleapps-statusline"),
  );
  fails("AP-3-9", (copy) =>
    copy.manifest((json) => (json.description = `Claude Code only. ${String(json.description)}`)),
  );
  fails("AP-3-10", (copy) => copy.text("simpleapps-statusline", "README.md", drop));
  fails("AP-3-10", (copy) =>
    copy.text("simpleapps-statusline", "README.md", (text) =>
      text.replace("**Claude Code only.**", "```\n**Claude Code only.**\n```\n"),
    ),
  );
  fails("AP-3-11", (copy) => copy.write("simpleapps-statusline", "skills/a/SKILL.md", ""));
  fails("AP-3-11", (copy) => copy.write("simpleapps-statusline", "commands/a.md", ""));
  fails("AP-3-11", (copy) => copy.write("simpleapps-statusline", ".mcp.json", "{}"));
});

test("a plugin that is not listed has no tags", () => {
  fails("AP-3-9", (copy) =>
    writeFileSync(join(copy.root, ".claude-plugin/marketplace.json"), "{}"),
  );
});

test("every connector is held to the same rules", () => {
  const second = (extra: Json) => (copy: Copy) =>
    copy.connector(
      (server, servers) => (servers.Second = { ...server, title: "Second", ...extra }),
    );
  passes(second({}));
  fails("AP-3-16", second({ url: "https://a.example/mcp" }));
  fails("AP-3-18", second({ url: "https://second.augur-mcp.com/mcp" }));
});

test("a connector: four fields, over HTTP, at an address we know, under one name", () => {
  for (const field of ["headers", "headersHelper", "oauth", "timeout"])
    fails("AP-3-14", (copy) => copy.connector((server) => (server[field] = {})));
  fails("AP-3-14", (copy) => copy.connector((server) => (server.description = " ")));
  fails("AP-3-14", (copy) => copy.connector((server) => delete server.title));
  fails("AP-3-15", (copy) => copy.connector((server) => (server.type = "sse")));
  fails("AP-3-15", (copy) => copy.connector((server) => delete server.type));
  fails("AP-3-16", (copy) => copy.connector((server) => (server.url = "https://a.example/mcp")));
  fails("AP-3-16", (copy) =>
    copy.connector((server) => (server.url = "https://api.augur-mcp.com/${user_config.a}")),
  );
  fails("AP-3-17", (copy) => copy.connector((server) => (server.title = "Augur")));
  for (const id of ["AP-3-14", "AP-3-15", "AP-3-16", "AP-3-17"])
    fails(id, (copy) => copy.connector((_, servers) => (servers.Empty = null)));
});

test("a vendor's connector: only at a host on the list, and not at one that begins the same", () => {
  const vendor = (host: string, list?: string) => (copy: Copy) => {
    copy.text("augur-api", "README.md", (text) => `${text}\nhttps://${host}/mcp\n`);
    copy.connector((server) => (server.url = `https://${host}/mcp`));
    mkdirSync(join(copy.root, "specs"));
    if (list !== undefined) writeFileSync(join(copy.root, "specs/vendor-hosts.json"), list);
  };
  const list = JSON.stringify([{ host: "mcp.first.example" }, { host: "mcp.vendor.example" }]);
  passes(vendor("mcp.vendor.example", list));
  fails("AP-3-16", vendor("mcp.vendor.example.lookalike.example", list));
  fails("AP-3-16", vendor("mcp.other.example", list));
  // No list, or one that cannot be read, agrees to nobody
  for (const none of [undefined, "", "{}", "[1]", '["mcp.vendor.example"]'])
    fails("AP-3-16", vendor("mcp.vendor.example", none));
});

test("a connector's README: the address, and the policy under Privacy", () => {
  const readme = (from: string, to: string) => (copy: Copy) =>
    copy.text("augur-api", "README.md", (text) => text.replaceAll(from, to));
  fails("AP-3-18", readme("https://api.augur-mcp.com/mcp", "https://api.example/mcp"));
  fails("AP-3-18", readme("## Privacy", "## Your data"));
  fails("AP-3-18", readme("https://www.simpleapps.com/privacy", "https://www.simpleapps.com"));
  fails("AP-3-18", readme("## Privacy", "## Privacy\n\n## Data"));
  for (const fence of ["~~~", "```"])
    fails("AP-3-18", readme("## Privacy", `${fence}\n## Privacy`));
  fails("AP-3-18", (copy) => copy.remove("augur-api", "README.md"));
});

test("hooks: hooks or modules, and every file they name is there", () => {
  const plugin = "simpleapps-worktrees";
  const hooks = (text: string) => (copy: Copy) => copy.write(plugin, "hooks/hooks.json", text);
  fails("AP-3-19", hooks("{ not json"));
  fails("AP-3-19", hooks("null"));
  fails("AP-3-19", hooks("{}"));
  fails("AP-3-19", hooks('{ "hooks": null }'));
  fails("AP-3-19", hooks('{ "hooks": [], "modules": {} }'));
  fails("AP-3-20", (copy) => copy.remove(plugin, "scripts/worktree.ts"));
  const quoted = (file: string) =>
    JSON.stringify({ hooks: { Stop: [{ command: `node "\${CLAUDE_PLUGIN_ROOT}/${file}"` }] } });
  fails("AP-3-20", hooks(quoted("scripts/none.ts")));
  fails("AP-3-20", hooks(quoted("scripts")));
  passes(hooks(quoted("scripts/worktree.ts")));
});

test("a language server: a program, its file types, and no license key", () => {
  const plugin = "augur-php-lsp";
  fails("AP-3-21", (copy) => copy.server((server) => (server.command = "intelephense --stdio")));
  fails("AP-3-21", (copy) => copy.server((server) => (server.command = ["intelephense"])));
  for (const id of ["AP-3-21", "AP-3-22"])
    for (const text of ["{ not json", "[]", '{ "a": "not a server" }'])
      fails(id, (copy) => copy.write(plugin, ".lsp.json", text));
  passes((copy) => copy.server((server) => (server.command = "/opt/my tools/server")));
  fails("AP-3-22", (copy) => copy.write(plugin, ".lsp.json", "{}"));
  fails("AP-3-22", (copy) => copy.server((server) => (server.extensionToLanguage = ["php"])));
  fails("AP-3-22", (copy) =>
    copy.server((server) => (server.extensionToLanguage = { php: "php" })),
  );
  fails("AP-3-23", (copy) =>
    copy.server((server) => (object(object(server.settings).intelephense).licenceKey = "a")),
  );
  fails("AP-3-23", (copy) => copy.server((server) => (server.list = [{ licenseKey: "a" }])));
});

test("no plugin folder is an error, never a pass", () => {
  assert.throws(() => pluginFacts(join(tmp, "none")), /no plugin folder/);
});

test("AP-3-12: a plugin for every surface has a part that chat loads", () => {
  // Without its connector, the copy of augur-api has nothing left for chat
  fails("AP-3-12", (copy) => copy.remove("augur-api", ".mcp.json"));
  passes((copy) => {
    copy.remove("augur-api", ".mcp.json");
    copy.write("augur-api", "skills/a/SKILL.md", "");
  });
});
