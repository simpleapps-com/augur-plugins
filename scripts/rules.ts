//@ backend dafny

/* The marketplace's rules, each a small pure function proved with LemmaScript → Dafny
   (`pnpm proofs`; model: models/Marketplace.dfy; link: models/links/scripts-rules.dfy).
   `validate.ts` decides with these, and the specs' facts scripts read files with them. */

/** A code unit 0-9. */
function isDigitCode(c: number): boolean {
  //@ verify
  //@ ensures \result <==> (c >= 48 && c <= 57)
  return c >= 48 && c <= 57;
}

/** A code unit a-z. */
function isLowerCode(c: number): boolean {
  //@ verify
  //@ ensures \result <==> (c >= 97 && c <= 122)
  return c >= 97 && c <= 122;
}

/** Where the run of code units passing `ok` that starts at `i` ends: the first index from `i`
    whose code unit fails `ok`, or the end. Every scan in these rules is this one, proved once
    (model: Marketplace.ScanEnd). */
function scanEnd(s: string, i: number, ok: (c: number) => boolean): number {
  //@ verify
  //@ pure
  //@ type i nat
  //@ requires i <= s.length
  let j = i;
  while (j < s.length && ok(s.charCodeAt(j))) {
    //@ invariant i <= j && j <= s.length
    //@ decreases s.length - j
    j = j + 1;
  }
  return j;
}

/** `w` occurs in `s` at `i` or later. */
function occursFrom(s: string, w: string, i: number): boolean {
  //@ verify
  //@ pure
  //@ type i nat
  //@ requires i >= 0
  let j = i;
  while (j + w.length <= s.length && s.slice(j, j + w.length) !== w) {
    //@ invariant i <= j
    //@ decreases s.length - j
    j = j + 1;
  }
  return j + w.length <= s.length;
}

/** A code unit of JavaScript's whitespace, the regex `\s` (model: augur-formal's
    Foundation.JsSpaceCode). */
function isWhiteUnit(c: number): boolean {
  //@ verify
  return isLowWhite(c) || isHighWhite(c);
}

/** Whitespace below 256: tab to carriage return, space, no-break space. */
function isLowWhite(c: number): boolean {
  //@ verify
  return (c >= 9 && c <= 13) || c === 32 || c === 160;
}

/** Whitespace above 256: Ogham, the general punctuation spaces, the line and paragraph
    separators, ideographic space, and the byte-order mark. */
function isHighWhite(c: number): boolean {
  //@ verify
  return (
    c === 5760 ||
    (c >= 8192 && c <= 8202) ||
    c === 8232 ||
    c === 8233 ||
    c === 8239 ||
    c === 8287 ||
    c === 12288 ||
    c === 65279
  );
}

/** `lines` holds `x` from `i` on. */
function holdsLine(lines: string[], x: string, i: number): boolean {
  //@ verify
  //@ pure
  //@ type i nat
  let j = i;
  while (j < lines.length && lines[j] !== x) {
    //@ invariant i <= j
    //@ decreases lines.length - j
    j = j + 1;
  }
  return j < lines.length;
}

/** A line of a `.dfy` added by hand: its `.dfy.gen` holds no such line (model: Marketplace.IsAdded). */
export function isAdded(line: string, generated: string[]): boolean {
  //@ verify
  return !holdsLine(generated, line, 0);
}

/** A code unit that is not JavaScript whitespace. */
function isNotWhiteUnit(c: number): boolean {
  //@ verify
  return !isWhiteUnit(c);
}

/** The file a LemmaScript-files.txt line names: its first word, `line.trim().split(/\s+/)[0]`
    (model: Marketplace.ListedFile). */
export function listedFile(line: string): string {
  //@ verify
  const start = scanEnd(line, 0, isWhiteUnit);
  const end = scanEnd(line, start, isNotWhiteUnit);
  return line.slice(start, end);
}

/** A frontmatter field: its key and its value. */
export interface FmField {
  key: string;
  value: string;
}

/** A code unit of a field's key: a-z, A-Z, _ or -. */
function isKeyCode(c: number): boolean {
  //@ verify
  return (c >= 65 && c <= 90) || (c >= 97 && c <= 122) || c === 95 || c === 45;
}

/** A code unit that `.` in a regex matches: anything but a line end. */
function isNotLineEnd(c: number): boolean {
  //@ verify
  return c !== 10 && c !== 13 && c !== 8232 && c !== 8233;
}

function isQuoteCode(c: number): boolean {
  //@ verify
  return c === 34 || c === 39;
}

/** Where a file's frontmatter body ends, the first "\n---" after "---\n", or -1
    (model: Marketplace.FrontmatterEnd). */
export function frontmatterEnd(text: string): number {
  //@ verify
  if (text.length < 4 || text.slice(0, 4) !== "---\n") return -1;
  return indexFrom(text, "\n---", 4);
}

/** The colon after a field line's key, or -1 when the line is not a field
    (model: Marketplace.FieldColon). */
function fieldColon(line: string): number {
  //@ verify
  const k = scanEnd(line, 0, isKeyCode);
  if (k === 0 || k === line.length || line.charCodeAt(k) !== 58) return -1;
  const a = scanEnd(line, k + 1, isWhiteUnit);
  return scanEnd(line, a, isNotLineEnd) === line.length ? k : -1;
}

/** One quote off the start, then one off the end (model: Marketplace.StripQuotes). */
function stripQuotes(v: string): string {
  //@ verify
  const a = v.length > 0 && isQuoteCode(v.charCodeAt(0)) ? 1 : 0;
  const b = v.length > a && isQuoteCode(v.charCodeAt(v.length - 1)) ? v.length - 1 : v.length;
  return v.slice(a, b);
}

/** Down from `j` to `lo`, past the whitespace that ends `s[lo..j]`. */
function trimEndFrom(s: string, j: number, lo: number): number {
  //@ verify
  //@ pure
  //@ type j nat
  //@ type lo nat
  //@ requires lo <= j && j <= s.length
  let k = j;
  while (k > lo && isWhiteUnit(s.charCodeAt(k - 1))) {
    //@ invariant lo <= k && k <= j
    //@ decreases k
    k = k - 1;
  }
  return k;
}

/** `s.trim()` (model: augur-formal Utils.Trim). */
function trimWhite(s: string): string {
  //@ verify
  const a = scanEnd(s, 0, isWhiteUnit);
  return s.slice(a, trimEndFrom(s, s.length, a));
}

/** The field a line holds, its colon at `k` (model: Marketplace.FieldAt). */
function fieldAt(line: string, k: number): FmField {
  //@ verify
  //@ type k nat
  //@ requires k < line.length
  const a = scanEnd(line, k + 1, isWhiteUnit);
  return { key: line.slice(0, k), value: trimWhite(stripQuotes(line.slice(a, line.length))) };
}

/** The first index from `i` holding code unit `c`, or -1. */
function codeIndexFrom(s: string, c: number, i: number): number {
  //@ verify
  //@ pure
  //@ type i nat
  let j = i;
  while (j < s.length && s.charCodeAt(j) !== c) {
    //@ invariant i <= j
    //@ decreases s.length - j
    j = j + 1;
  }
  return j < s.length ? j : -1;
}

/** The fields of `body.split("\n")` from `i` on, in order. */
function fieldsFrom(body: string, i: number): FmField[] {
  //@ verify
  //@ pure
  //@ type i nat
  //@ requires i <= body.length + 1
  let j = i;
  const out: FmField[] = [];
  while (j <= body.length) {
    //@ invariant i <= j && j <= body.length + 1
    //@ decreases body.length + 1 - j
    const k = codeIndexFrom(body, 10, j);
    const end = k < 0 ? body.length : k;
    const line = body.slice(j, end);
    const c = fieldColon(line);
    if (c >= 0) out.push(fieldAt(line, c));
    j = end + 1;
  }
  return out;
}

/** A file's frontmatter fields, in order; none without frontmatter
    (model: Marketplace.FrontmatterFields). */
export function frontmatterFields(text: string): FmField[] {
  //@ verify
  const end = frontmatterEnd(text);
  if (end < 0) return [];
  return fieldsFrom(text.slice(4, end), 0);
}

/** A code unit a hook's file path may hold: not `"`, not whitespace. */
function isPathCode(c: number): boolean {
  //@ verify
  return c !== 34 && !isWhiteUnit(c);
}

/** The files named after each "${CLAUDE_PLUGIN_ROOT}/" from `i` on, left to right. */
function hookFilesFrom(s: string, i: number): string[] {
  //@ verify
  //@ pure
  //@ type i nat
  //@ requires i <= s.length
  let j = i;
  const out: string[] = [];
  while (j < s.length) {
    //@ invariant i <= j && j <= s.length
    //@ decreases s.length - j
    const start = j + 22;
    const e =
      start <= s.length && s.slice(j, start) === "${CLAUDE_PLUGIN_ROOT}/"
        ? scanEnd(s, start, isPathCode)
        : start;
    if (e > start) {
      out.push(s.slice(start, e));
      j = e;
    } else {
      j = j + 1;
    }
  }
  return out;
}

/** The files a hooks.json runs, each `${CLAUDE_PLUGIN_ROOT}/<file>` (model:
    Marketplace.HookFilesFrom). */
export function hookFiles(text: string): string[] {
  //@ verify
  return hookFilesFrom(text, 0);
}

/** The first index from `i` where `w` occurs in `s`, or -1: `s.indexOf(w, i)`. */
function indexFrom(s: string, w: string, i: number): number {
  //@ verify
  //@ pure
  //@ type i nat
  let j = i;
  while (j + w.length <= s.length && s.slice(j, j + w.length) !== w) {
    //@ invariant i <= j
    //@ decreases s.length - j
    j = j + 1;
  }
  return j + w.length <= s.length ? j : -1;
}

/** `s` from `i` on without its fenced blocks, "```" to the next "```". */
function noFencesFrom(s: string, i: number): string {
  //@ verify
  //@ pure
  //@ type i nat
  //@ requires i <= s.length
  let j = i;
  let out = "";
  while (j < s.length) {
    //@ invariant i <= j && j <= s.length
    //@ decreases s.length - j
    const end = j + 3 <= s.length && s.slice(j, j + 3) === "```" ? indexFrom(s, "```", j + 3) : -1;
    if (end >= 0) {
      j = end + 3;
    } else {
      out = out + s.slice(j, j + 1);
      j = j + 1;
    }
  }
  return out;
}

/** `s` from `i` on without its inline code spans, "`" to the next "`". */
function noInlineFrom(s: string, i: number): string {
  //@ verify
  //@ pure
  //@ type i nat
  //@ requires i <= s.length
  let j = i;
  let out = "";
  while (j < s.length) {
    //@ invariant i <= j && j <= s.length
    //@ decreases s.length - j
    const end = s.charCodeAt(j) === 96 ? indexFrom(s, "`", j + 1) : -1;
    if (end >= 0) {
      j = end + 1;
    } else {
      out = out + s.slice(j, j + 1);
      j = j + 1;
    }
  }
  return out;
}

/** A command's prose: its text without fenced blocks, then without inline code
    (model: Marketplace.ProseOf). */
function proseOf(text: string): string {
  //@ verify
  return noInlineFrom(noFencesFrom(text, 0), 0);
}

/** The first quote, `"` or `'`, from `i`, or the end. */
function quoteEnd(s: string, i: number): number {
  //@ verify
  //@ pure
  //@ type i nat
  //@ requires i <= s.length
  let j = i;
  while (j < s.length && s.charCodeAt(j) !== 34 && s.charCodeAt(j) !== 39) {
    //@ invariant i <= j && j <= s.length
    //@ decreases s.length - j
    j = j + 1;
  }
  return j;
}

/** Where a `Skill("X")` starting at `i` ends (its closing quote), or -1
    (model: Marketplace.RefEnd). */
function refEnd(s: string, i: number): number {
  //@ verify
  //@ type i nat
  //@ requires i < s.length
  if (i + 7 > s.length || s.slice(i, i + 6) !== "Skill(") return -1;
  if (s.charCodeAt(i + 6) !== 34 && s.charCodeAt(i + 6) !== 39) return -1;
  const k = quoteEnd(s, i + 7);
  return k > i + 7 && k + 1 < s.length && s.charCodeAt(k + 1) === 41 ? k : -1;
}

/** Each `Skill("X")`'s X from `i` on, left to right. */
function skillRefsFrom(s: string, i: number): string[] {
  //@ verify
  //@ pure
  //@ type i nat
  //@ requires i <= s.length
  let j = i;
  const out: string[] = [];
  while (j < s.length) {
    //@ invariant i <= j && j <= s.length
    //@ decreases s.length - j
    const end = refEnd(s, j);
    if (end >= 0) {
      out.push(s.slice(j + 7, end));
      j = end + 2;
    } else {
      j = j + 1;
    }
  }
  return out;
}

/** Every `Skill("X")` a command's prose loads, code left out (model: Marketplace.SkillRefsFrom
    of Marketplace.ProseOf). */
export function skillRefs(text: string): string[] {
  //@ verify
  const prose = proseOf(text);
  return skillRefsFrom(prose, 0);
}

/** The skill a reference names: `plugin:skill` its second part, a bare name itself
    (model: Marketplace.SkillNameOf). */
export function skillNameOf(ref: string): string {
  //@ verify
  const c = indexFrom(ref, ":", 0);
  if (c < 0) return ref;
  const d = indexFrom(ref, ":", c + 1);
  return d < 0 ? ref.slice(c + 1, ref.length) : ref.slice(c + 1, d);
}

/** A shared block: its name and the text between its tags. */
export interface SharedBlock {
  name: string;
  body: string;
}

/** The end of the run of a-z and - from `i`. */
function sharedNameEnd(s: string, i: number): number {
  //@ verify
  //@ pure
  //@ type i nat
  //@ requires i <= s.length
  let j = i;
  while (
    j < s.length &&
    ((s.charCodeAt(j) >= 97 && s.charCodeAt(j) <= 122) || s.charCodeAt(j) === 45)
  ) {
    //@ invariant i <= j && j <= s.length
    //@ decreases s.length - j
    j = j + 1;
  }
  return j;
}

/** Where the name of an opening tag at `i` ends, " -->" after it, or -1
    (model: Marketplace.OpenEnd). */
function openEnd(s: string, i: number): number {
  //@ verify
  //@ type i nat
  //@ requires i < s.length
  if (i + 12 > s.length || s.slice(i, i + 12) !== "<!-- shared:") return -1;
  const n = sharedNameEnd(s, i + 12);
  return n > i + 12 && n + 4 <= s.length && s.slice(n, n + 4) === " -->" ? n : -1;
}

/** Each shared block from `i` on, left to right, never overlapping. */
function sharedFrom(s: string, i: number): SharedBlock[] {
  //@ verify
  //@ pure
  //@ type i nat
  //@ requires i <= s.length
  let j = i;
  const out: SharedBlock[] = [];
  while (j < s.length) {
    //@ invariant i <= j && j <= s.length
    //@ decreases s.length - j
    const n = openEnd(s, j);
    const name = n >= 0 ? s.slice(j + 12, n) : "";
    const close = n >= 0 ? indexFrom(s, "<!-- /shared:" + name + " -->", n + 4) : -1;
    if (close >= 0) {
      out.push({ name: name, body: s.slice(n + 4, close) });
      j = close + 13 + name.length + 4;
    } else {
      j = j + 1;
    }
  }
  return out;
}

/** A SKILL.md's shared blocks, `<!-- shared:<name> -->` to the first matching
    `<!-- /shared:<name> -->` (model: Marketplace.SharedFrom). */
export function sharedBlocks(text: string): SharedBlock[] {
  //@ verify
  return sharedFrom(text, 0);
}

/** The end of the run of JavaScript whitespace from `i`. */
function spaceEnd(s: string, i: number): number {
  //@ verify
  //@ pure
  //@ type i nat
  //@ requires i <= s.length
  let j = i;
  while (j < s.length && isWhiteUnit(s.charCodeAt(j))) {
    //@ invariant i <= j && j <= s.length
    //@ decreases s.length - j
    j = j + 1;
  }
  return j;
}

/** Where a marker, `<!--`, whitespace, an optional `/`, `shared:`, at `i` ends, or -1
    (model: Marketplace.MarkerEnd). */
function markerEnd(s: string, i: number): number {
  //@ verify
  //@ type i nat
  //@ requires i < s.length
  if (i + 4 > s.length || s.slice(i, i + 4) !== "<!--") return -1;
  const j = spaceEnd(s, i + 4);
  const k = j < s.length && s.charCodeAt(j) === 47 ? j + 1 : j;
  return k + 7 <= s.length && s.slice(k, k + 7) === "shared:" ? k + 7 : -1;
}

/** The markers from `i` on. */
function markerCountFrom(s: string, i: number): number {
  //@ verify
  //@ pure
  //@ type i nat
  //@ requires i <= s.length
  let j = i;
  let count = 0;
  while (j < s.length) {
    //@ invariant i <= j && j <= s.length && count >= 0
    //@ decreases s.length - j
    const e = markerEnd(s, j);
    if (e >= 0) {
      count = count + 1;
      j = e;
    } else {
      j = j + 1;
    }
  }
  return count;
}

/** How many shared-block markers a text holds; each must belong to a block, so they are twice
    the blocks (model: Marketplace.MarkerCountFrom). */
export function sharedMarkers(text: string): number {
  //@ verify
  return markerCountFrom(text, 0);
}

/** A code unit of the regex `\w`: A-Z, a-z, 0-9 or "_". */
function isWordCode(c: number): boolean {
  //@ verify
  //@ ensures \result <==> ((c >= 65 && c <= 90) || (c >= 97 && c <= 122) || (c >= 48 && c <= 57) || c === 95)
  return (c >= 65 && c <= 90) || isLowerCode(c) || isDigitCode(c) || c === 95;
}

/** `w` stands alone at `i`: the regex `\bw\b` matches there. */
function wordAt(s: string, w: string, i: number): boolean {
  //@ verify
  //@ type i nat
  //@ requires i >= 0
  return (
    i + w.length <= s.length &&
    s.slice(i, i + w.length) === w &&
    (i === 0 || !isWordCode(s.charCodeAt(i - 1))) &&
    (i + w.length === s.length || !isWordCode(s.charCodeAt(i + w.length)))
  );
}

/** `w` stands alone at `i` or later. */
function wordFrom(s: string, w: string, i: number): boolean {
  //@ verify
  //@ pure
  //@ type i nat
  //@ requires i >= 0
  let j = i;
  while (j + w.length <= s.length && !wordAt(s, w, j)) {
    //@ invariant i <= j
    //@ decreases s.length - j
    j = j + 1;
  }
  return j + w.length <= s.length;
}

/** The length of a Dafny character literal at `i`, `'c'` or `'\c'`, or 0 for none (any other
    `'` is part of a name, `x'`). */
function charLiteralAt(s: string, i: number): number {
  //@ verify
  //@ type i nat
  //@ requires i < s.length
  if (s.charCodeAt(i) !== 39) return 0;
  if (i + 2 < s.length && s.charCodeAt(i + 1) !== 92 && s.charCodeAt(i + 2) === 39) return 3;
  if (i + 3 < s.length && s.charCodeAt(i + 1) === 92 && s.charCodeAt(i + 3) === 39) return 4;
  return 0;
}

/** A `//` comment starts at `i`. */
function commentAt(s: string, i: number): boolean {
  //@ verify
  //@ type i nat
  //@ requires i < s.length
  return s.charCodeAt(i) === 47 && i + 1 < s.length && s.charCodeAt(i + 1) === 47;
}

/** A Dafny line's code from `i` on, inside a string literal or not: the `//` comment cut off,
    and each string and character literal's contents blanked to spaces, so a construct named in
    a literal never reads as code (model: augur-formal CodeScans.CodeFrom). */
function codeFrom(s: string, i: number, inString: boolean): string {
  //@ verify
  //@ pure
  //@ type i nat
  //@ requires i >= 0
  let j = i;
  let quoted = inString;
  let code = "";
  while (j < s.length) {
    //@ invariant i <= j
    //@ decreases s.length - j
    const c = s.charCodeAt(j);
    if (quoted) {
      if (c === 92) {
        code = code + (j + 1 < s.length ? "  " : " ");
        j = j + 2;
      } else if (c === 34) {
        code = code + '"';
        quoted = false;
        j = j + 1;
      } else {
        code = code + " ";
        j = j + 1;
      }
    } else if (commentAt(s, j)) {
      j = s.length;
    } else if (c === 34) {
      code = code + '"';
      quoted = true;
      j = j + 1;
    } else if (charLiteralAt(s, j) === 3) {
      code = code + "   ";
      j = j + 3;
    } else if (charLiteralAt(s, j) === 4) {
      code = code + "    ";
      j = j + 4;
    } else {
      code = code + s.slice(j, j + 1);
      j = j + 1;
    }
  }
  return code;
}

/** A line of hand-written Dafny escapes the proof: its code holds `assume`, `expect`,
    `{:axiom}`, `{:verify false}` or `{:trusted}` (model: Marketplace.EscapesProof, over
    augur-formal's CodeScans). */
export function escapesProof(line: string): boolean {
  //@ verify
  const code = codeFrom(line, 0, false);
  return (
    wordFrom(code, "assume", 0) ||
    wordFrom(code, "expect", 0) ||
    occursFrom(code, "{:axiom}", 0) ||
    occursFrom(code, "{:verify false}", 0) ||
    occursFrom(code, "{:trusted}", 0)
  );
}
