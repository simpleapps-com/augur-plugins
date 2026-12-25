import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdir, mkdtemp, rm, symlink, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import { after, test } from "node:test";
import { fileURLToPath } from "node:url";

import { report, validate } from "./validate.ts";

const SCRIPT = join(dirname(fileURLToPath(import.meta.url)), "validate.ts");
const roots: string[] = [];

after(async () => {
  for (const root of roots) await rm(root, { recursive: true, force: true });
});

/** A valid one-plugin repo, with `files` (path → text) laid over it. */
async function repo(files = {}) {
  const root = await mkdtemp(join(tmpdir(), "validate-"));
  roots.push(root);
  const base = {
    "plugins/demo/.mcp.json": JSON.stringify({ mcpServers: { Demo: {} } }),
  };
  for (const [path, text] of Object.entries({ ...base, ...files })) {
    await mkdir(dirname(join(root, path)), { recursive: true });
    await writeFile(join(root, path), text);
  }
  return root;
}

test("a valid repo passes and counts its plugins; a file in plugins/ is not one", async () => {
  const root = await repo({ "plugins/notes.txt": "a file, not a plugin" });
  assert.deepEqual(await validate(root), { errors: [], pluginCount: 1 });
});

test(".mcp.json: JSON with an mcpServers object, so AP-3 sees every connector", async () => {
  const root = await repo({
    "plugins/broken/.mcp.json": "{ not json",
    "plugins/list/.mcp.json": JSON.stringify({ mcpServers: [] }),
    "plugins/null/.mcp.json": "null",
    "plugins/nulled/.mcp.json": JSON.stringify({ mcpServers: null }),
    "plugins/shapes/.mcp.json": JSON.stringify({ servers: {} }),
  });
  assert.deepEqual(
    (await validate(root)).errors,
    ["broken", "list", "null", "nulled", "shapes"].map(
      (plugin) => `plugins/${plugin}/.mcp.json MUST be JSON with an "mcpServers" object`,
    ),
  );
});

test("proofs: proved files are listed, and hand-written Dafny never escapes the proof", async () => {
  const proved = "//@ backend dafny\nexport function f() {}\n";
  const good = await repo({
    "LemmaScript-files.txt": "scripts/rules.ts 30\nplugins/demo/scripts/pane-rules.ts\n",
    "scripts/rules.ts": proved,
    "plugins/demo/scripts/pane-rules.ts": proved,
    "plugins/demo/scripts/pane-rules.dfy.gen": "function g(): int { 2 }\n",
    "plugins/demo/scripts/pane-rules.dfy": "function g(): int { 2 }\n",
    "scripts/plain.ts": "export const x = 1;\n",
    "scripts/rules.dfy.gen": "function f(): int { 1 }\n",
    "scripts/rules.dfy":
      'function f(): int { 1 }\n// assume nothing: comments are fine\nconst s := "assume"; // and so are literals\n',
    "models/README.md": "not Dafny",
    "models/Model.dfy": "module M {}\n",
  });
  assert.deepEqual((await validate(good)).errors, []);

  const bad = await repo({
    "scripts/unlisted.ts": proved,
    "scripts/rules.dfy.gen": "function f(): int { 1 }\n",
    "scripts/rules.dfy": "function f(): int { 1 }\nlemma L() { assume false; }\n",
    "scripts/orphan.dfy": 'method M() { expect true; }\nconst t := "//"; assume false;\n',
    "models/Model.dfy": "lemma {:axiom} A()\n",
    "models/links/link.dfy": "lemma {:verify false} B() {}\n",
    "plugins/demo/scripts/pane-rules.ts": proved,
    "plugins/demo/scripts/pane-rules.dfy": "lemma {:trusted} T() {}\n",
    "plugins/demo/skills/tool/scripts/tool-rules.ts": proved,
    "plugins/demo/skills/tool/scripts/tool-rules.dfy": "lemma {:axiom} S()\n",
  });
  assert.deepEqual((await validate(bad)).errors, [
    "scripts/orphan.dfy escapes the proof: method M() { expect true; }",
    'scripts/orphan.dfy escapes the proof: const t := "//"; assume false;',
    "scripts/rules.dfy escapes the proof: lemma L() { assume false; }",
    "scripts/unlisted.ts is proved but not listed in LemmaScript-files.txt",
    "plugins/demo/scripts/pane-rules.dfy escapes the proof: lemma {:trusted} T() {}",
    "plugins/demo/scripts/pane-rules.ts is proved but not listed in LemmaScript-files.txt",
    "plugins/demo/skills/tool/scripts/tool-rules.dfy escapes the proof: lemma {:axiom} S()",
    "plugins/demo/skills/tool/scripts/tool-rules.ts is proved but not listed in LemmaScript-files.txt",
    "models/Model.dfy escapes the proof: lemma {:axiom} A()",
    "models/links/link.dfy escapes the proof: lemma {:verify false} B() {}",
  ]);
});

test("a folder with no plugins is an error, never a pass", async () => {
  const root = await mkdtemp(join(tmpdir(), "validate-empty-"));
  roots.push(root);
  assert.deepEqual(await validate(root), {
    errors: ["No plugin folder in plugins/"],
    pluginCount: 0,
  });
});

test("report: pass, and failure with exit code 1", () => {
  assert.deepEqual(report({ errors: [], pluginCount: 3 }), {
    text: "PASS: 3 plugin(s) validated",
    exitCode: 0,
  });
  assert.deepEqual(report({ errors: ["e1", "e2"], pluginCount: 1 }), {
    text: "FAIL (2):\n  - e1\n  - e2",
    exitCode: 1,
  });
});

const UNREADABLE = { "plugins/demo/.mcp.json": "{ not json" };
const FAILED = `FAIL (1):\n  - plugins/demo/.mcp.json MUST be JSON with an "mcpServers" object\n`;

test("run directly, it prints the report and sets the exit code", async () => {
  const pass = spawnSync(process.execPath, [SCRIPT], { cwd: await repo(), encoding: "utf8" });
  assert.equal(pass.status, 0);
  assert.equal(pass.stdout, "PASS: 1 plugin(s) validated\n");
  const fail = spawnSync(process.execPath, [SCRIPT], {
    cwd: await repo(UNREADABLE),
    encoding: "utf8",
  });
  assert.equal(fail.status, 1);
  assert.equal(fail.stdout, FAILED);
});

test("run through a symlink, it still validates", async () => {
  const linkDir = await mkdtemp(join(tmpdir(), "validate-link-"));
  roots.push(linkDir);
  const link = join(linkDir, "validate.ts");
  await symlink(SCRIPT, link);
  const fail = spawnSync(process.execPath, [link], {
    cwd: await repo(UNREADABLE),
    encoding: "utf8",
  });
  assert.equal(fail.status, 1);
  assert.equal(fail.stdout, FAILED);
});
