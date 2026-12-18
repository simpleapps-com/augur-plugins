// The proved decisions of `openapi-op` (model: models/OpenApi.dfy, link:
// models/links/openapi-rules.dfy). openapi-op-cli.ts walks the JSON and writes the output; what a
// pointer token reads as, which refs are local, which keys index an array, which methods exist,
// which paths are near, which refs are cycles and how each outcome exits are decided here.

/** A reference into the same document, `#/…` (model: OpenApi.IsLocalRef). */
export function isLocalRef(ref: string): boolean {
  //@ verify
  return ref.length >= 2 && ref.slice(0, 2) === "#/";
}

/** A pointer token read from `i` on: "~1" is "/", "~0" is "~", left to right (RFC 6901 §4). */
function decodeFrom(t: string, i: number): string {
  //@ verify
  //@ pure
  //@ type i nat
  //@ requires i <= t.length
  let j = i;
  let out = "";
  while (j < t.length) {
    //@ invariant i <= j && j <= t.length
    //@ decreases t.length - j
    const next = j + 1 < t.length ? t.charCodeAt(j + 1) : -1;
    if (t.charCodeAt(j) === 126 && next === 49) {
      out = out + "/";
      j = j + 2;
    } else if (t.charCodeAt(j) === 126 && next === 48) {
      out = out + "~";
      j = j + 2;
    } else {
      out = out + t.slice(j, j + 1);
      j = j + 1;
    }
  }
  return out;
}

/** A pointer token as the key it names (model: OpenApi.Decode). */
export function decodeToken(t: string): string {
  //@ verify
  return decodeFrom(t, 0);
}

/** Every code unit from `i` on is a digit 0-9. */
function digitsFrom(k: string, i: number): boolean {
  //@ verify
  //@ pure
  //@ type i nat
  //@ requires i <= k.length
  let j = i;
  while (j < k.length && k.charCodeAt(j) >= 48 && k.charCodeAt(j) <= 57) {
    //@ invariant i <= j && j <= k.length
    //@ decreases k.length - j
    j = j + 1;
  }
  return j === k.length;
}

/** A token that indexes an array: "0", or 1-15 digits with no leading zero (RFC 6901 §4), so
    `Number` reads it exactly (model: OpenApi.IsArrayIndex). */
export function isArrayIndex(k: string): boolean {
  //@ verify
  if (k.length < 1 || k.length > 15) return false;
  if (k === "0") return true;
  return k.charCodeAt(0) >= 49 && k.charCodeAt(0) <= 57 && digitsFrom(k, 1);
}

/** An operation field of a Path Item (model: OpenApi.IsMethod). */
export function isMethodName(m: string): boolean {
  //@ verify
  return (
    m === "get" ||
    m === "put" ||
    m === "post" ||
    m === "delete" ||
    m === "options" ||
    m === "head" ||
    m === "patch" ||
    m === "trace"
  );
}

/** `x` occurs in `s` at an index from `i` on: `s.includes(x, i)`. */
function refIncludes(s: string, x: string, i: number): boolean {
  //@ verify
  //@ pure
  //@ type i nat
  //@ requires i <= s.length
  let j = i;
  while (j + x.length <= s.length && s.slice(j, j + x.length) !== x) {
    //@ invariant i <= j
    //@ decreases s.length - j
    j = j + 1;
  }
  return j + x.length <= s.length;
}

/** A path offered when `path` is missing: either holds the other (model: OpenApi.IsNear). */
export function isNearPath(p: string, path: string): boolean {
  //@ verify
  return refIncludes(p, path, 0) || refIncludes(path, p, 0);
}

/** `open` holds `ref` from `i` on. */
function openFrom(open: string[], ref: string, i: number): boolean {
  //@ verify
  //@ pure
  //@ type i nat
  let j = i;
  while (j < open.length && open[j] !== ref) {
    //@ invariant i <= j
    //@ decreases open.length - j
    j = j + 1;
  }
  return j < open.length;
}

/** `ref` is still being expanded: a cycle (model: OpenApi.IsCycle). */
export function isCycle(ref: string, open: string[]): boolean {
  //@ verify
  return openFrom(open, ref, 0);
}

/** How a run ends (model: OpenApi.Outcome). */
export type OpOutcome =
  "badArgs" | "notJson" | "notOpenApi" | "notMethod" | "noPath" | "noMethod" | "found";

/** Bad input exits 2, an operation not there exits 1, one found exits 0 (model: OpenApi.ExitCode). */
export function exitCode(o: OpOutcome): number {
  //@ verify
  if (o === "found") return 0;
  if (o === "noPath" || o === "noMethod") return 1;
  return 2;
}
