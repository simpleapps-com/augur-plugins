// Pins each proved rule in rules.ts to the runtime: the proof says what the Dafny model decides;
// these say JavaScript decides the same, against the regex each rule replaced as the oracle.
import assert from "node:assert/strict";
import { test } from "node:test";

import {
  escapesProof,
  frontmatterEnd,
  frontmatterFields,
  hookFiles,
  isAdded,
  listedFile,
  sharedBlocks,
  sharedMarkers,
  skillNameOf,
  skillRefs,
} from "./rules.ts";

/** A seeded generator (mulberry32), so a failure reproduces. */
function random(seed) {
  let a = seed;
  return () => {
    a = (a + 0x6d2b79f5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

/** `count` strings of up to `max` characters drawn from `alphabet`, plus the `seeds`. */
function samples(alphabet, max, count, seeds) {
  const next = random(20261122);
  const out = [...seeds];
  for (let n = 0; n < count; n++) {
    const length = Math.floor(next() * (max + 1));
    let s = "";
    for (let i = 0; i < length; i++) s += alphabet[Math.floor(next() * alphabet.length)];
    out.push(s);
  }
  return out;
}

/**
 * `count` texts that hold `needle`, or a near miss (one code unit changed, or one dropped), between
 * random runs of `alphabet`, so both sides of a search are well covered.
 */
function embedded(needle: string, alphabet: string, count: number): string[] {
  const next = random(20261125);
  const pick = (s: string) => s[Math.floor(next() * s.length)] ?? "";
  const run = () => {
    let s = "";
    for (let i = Math.floor(next() * 6); i > 0; i--) s += pick(alphabet);
    return s;
  };
  const out: string[] = [];
  for (let n = 0; n < count; n++) {
    const at = Math.floor(next() * needle.length);
    const kind = Math.floor(next() * 3);
    const middle =
      kind === 0
        ? needle
        : kind === 1
          ? needle.slice(0, at) + pick(alphabet) + needle.slice(at + 1)
          : needle.slice(0, at) + needle.slice(at + 1);
    out.push(run() + middle + run());
  }
  return out;
}

test("isAdded as validate.ts had it", () => {
  const generated = ["a", "b", "", "  c"];
  for (const line of ["a", "b", "", "  c", "c", "A", "a "])
    assert.equal(isAdded(line, generated), !new Set(generated).has(line), JSON.stringify(line));
});

test("skillRefs and skillNameOf are the regexes and the split validate.ts had", () => {
  const oracleRefs = (text: string) => {
    const prose = text.replace(/```[\s\S]*?```/g, "").replace(/`[^`]*`/g, "");
    return [...prose.matchAll(/Skill\(["'](?<ref>[^"']+)["']\)/g)].map((m) =>
      String(m.groups?.ref),
    );
  };
  const pieces = ["```", "`", "Skill(", '"', "'", ")", "a", "b:c", ":", "\n", " ", "S"];
  const texts = samples(pieces, 14, 20000, [
    "",
    'Skill("repo")',
    'Load Skill("augur-build:repo") and `Skill("code")`',
    "```\nSkill(\"x\")\n``` Skill('y')",
    "Skill(\"a') Skill('') Skill(\"b\")",
  ]);
  for (const text of texts)
    assert.deepEqual(skillRefs(text), oracleRefs(text), JSON.stringify(text));
  for (const ref of ["repo", "augur-build:repo", "a:b:c", ":x", "x:", "", "::"]) {
    const [first, second] = ref.split(":");
    assert.equal(skillNameOf(ref), String(second ?? first), ref);
  }
});

test("frontmatterEnd and frontmatterFields are the regexes validate.ts had", () => {
  const oracle = (text: string) => {
    const m = text.match(/^---\n(?<body>[\s\S]*?)\n---/);
    if (!m?.groups) return null;
    const fields: { key: string; value: string }[] = [];
    for (const line of String(m.groups.body).split("\n")) {
      const kv = line.match(/^(?<key>[a-zA-Z_-]+):\s*(?<value>.*)$/);
      if (kv?.groups) {
        const value = String(kv.groups.value)
          .replace(/^["']|["']$/g, "")
          .trim();
        fields.push({ key: String(kv.groups.key), value });
      }
    }
    return fields;
  };
  const pieces = [
    "---\n",
    "\n---",
    "\n",
    "name",
    "a_b-C",
    ":",
    " ",
    "\t",
    '"',
    "'",
    "x",
    "\r",
    "\u2028",
  ];
  const texts = samples(pieces, 12, 30000, [
    "",
    "---\n---",
    "---\n\n---",
    '---\nname: "repo"\ndescription:  Ships code. \n---\nbody',
    "---\nkey:\r value\n---",
  ]).map((t) => (t.startsWith("---\n") ? t : "---\n" + t));
  for (const text of texts) {
    const old = oracle(text);
    assert.equal(frontmatterEnd(text) >= 0, old !== null, JSON.stringify(text));
    assert.deepEqual(frontmatterFields(text), old ?? [], JSON.stringify(text));
  }
  assert.equal(frontmatterEnd("name: x"), -1);
  assert.deepEqual(frontmatterFields("name: x"), []);
});

test("hookFiles is the ${CLAUDE_PLUGIN_ROOT}/<file> regex validate.ts had", () => {
  const ROOT = /\$\{CLAUDE_PLUGIN_ROOT\}\/(?<file>[^"\s]+)/g;
  const pieces = [
    "${CLAUDE_PLUGIN_ROOT}/",
    "${CLAUDE_PLUGIN_ROOT}",
    "/",
    '"',
    " ",
    "\u00a0",
    "a",
    "x.ts",
  ];
  const texts = samples(pieces, 10, 20000, ["", '"${CLAUDE_PLUGIN_ROOT}/hooks/run.ts"']);
  for (const text of texts) {
    const old = [...text.matchAll(ROOT)].map((m) => String(m.groups?.file));
    assert.deepEqual(hookFiles(text), old, JSON.stringify(text));
  }
});

test("listedFile is line.trim().split(/\\s+/)[0]", () => {
  // Every space JavaScript knows, and two characters it does not count as one
  const spaces = " \t\n\r\u000b\f\u00a0\u1680\u2000\u200a\u2028\u2029\u202f\u205f\u3000\ufeff";
  const pieces = ["a", "b.ts", "#", ...spaces, "\u180e", "\u200b"];
  const lines = samples(pieces, 8, 20000, ["", "   ", "scripts/rules.ts", "  x y  "]);
  for (const line of lines)
    assert.equal(listedFile(line), String(line.trim().split(/\s+/)[0]), JSON.stringify(line));
});

test("sharedBlocks and sharedMarkers are the regexes validate.ts had", () => {
  const BLOCK = /<!-- shared:([a-z-]+) -->([\s\S]*?)<!-- \/shared:\1 -->/g;
  const MARKER = /<!--\s*\/?shared:/g;
  const pieces = [
    "<!-- shared:help -->",
    "<!-- /shared:help -->",
    "<!-- shared:a-b -->",
    "<!-- /shared:a-b -->",
    "<!-- /shared:b -->",
    "<!--",
    " ",
    "\t",
    "/",
    "shared:",
    "x",
    "\n",
  ];
  const texts = samples(pieces, 10, 20000, ["", "<!-- shared:x --><!-- /shared:x -->"]);
  for (const text of texts) {
    const old = [...text.matchAll(BLOCK)].map((m) => ({ name: String(m[1]), body: String(m[2]) }));
    assert.deepEqual(sharedBlocks(text), old, JSON.stringify(text));
    assert.equal(sharedMarkers(text), [...text.matchAll(MARKER)].length, JSON.stringify(text));
  }
});

test("escapesProof is the old escape regex on a line with no literal", () => {
  // The regex and comment strip validate.ts used before: on a line with no quote, augur-formal's
  // CodePart only cuts the comment, so the two agree.
  const oracle = /\bassume\b|\{:axiom\}|\{:verify false\}|\{:trusted\}|\bexpect\b/;
  const alphabet = "a_1 /{:}xe";
  const lines = [
    ...samples("asumexpct_1 /{:}", 14, 20000, ["assume", "expect", "assumed", "//assume", ""]),
    ...embedded("assume", alphabet, 10000),
    ...embedded("expect", alphabet, 10000),
    ...embedded("{:axiom}", alphabet, 5000),
    ...embedded("{:verify false}", alphabet, 5000),
    ...embedded("{:trusted}", alphabet, 5000),
  ];
  for (const line of lines)
    assert.equal(
      escapesProof(line),
      oracle.test(line.replace(/\/\/.*$/, "")),
      JSON.stringify(line),
    );
});

test("escapesProof reads a construct in code, never in a literal or a comment", () => {
  const escapes = [
    "lemma L() { assume false; }",
    "  assume x > 0;",
    'var s := "//"; assume false;', // a // in a string is no comment
    "if c == 'a' { assume false; }", // after a character literal
    "if c == '\\'' { expect true; }", // after an escaped one
    "var x' := 1; assume x' == 1;", // a ' in a name
    "lemma {:axiom} A()",
  ];
  const fine = [
    'f("assume")',
    'f("a\\"assume\\"")', // an escaped quote stays in the string
    'f("ends \\', // a backslash at the end of the line
    "x // assume",
    "lemma assumed()",
    "var c := '\\x", // a ' that opens no literal
    "var c := 'x",
    "'",
    "",
  ];
  for (const line of escapes) assert.equal(escapesProof(line), true, line);
  for (const line of fine) assert.equal(escapesProof(line), false, line);
});
