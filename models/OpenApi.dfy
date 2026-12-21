// The model of the augur-services skill's `openapi-op` decisions
// (plugins/augur-build/skills/augur-services/scripts). Hand-written Dafny, written before the code
// (wiki Proofs). `openapi-rules.ts` is proved with LemmaScript and linked to it in
// `models/links/openapi-rules.dfy`. JSON Pointer is RFC 6901, on augur-formal's encoding of it
// (`Utils.PointerToken`); the shell keeps the JSON walk and the output.

include "Library.dfy"

module OpenApi {
  import U = AugurFormal.Utils

  // A reference into the same document: a URI fragment holding a JSON Pointer, `#/…` (RFC 6901
  // §6). Any other `$ref` (another file, a URL) is left as it is.
  predicate IsLocalRef(ref: string) { |ref| >= 2 && ref[..2] == "#/" }

  // RFC 6901 §4: a reference token is read by turning "~1" into "/" and then "~0" into "~". Read
  // left to right, as here, that is the same: "~01" is "~1", never "/".
  function Decode(t: string): string
    decreases |t|
  {
    if |t| == 0 then ""
    else if |t| >= 2 && t[0] == '~' && t[1] == '1' then "/" + Decode(t[2..])
    else if |t| >= 2 && t[0] == '~' && t[1] == '0' then "~" + Decode(t[2..])
    else [t[0]] + Decode(t[1..])
  }

  // Decoding undoes augur-formal's encoding: every key reads back as itself.
  lemma DecodeUndoesPointerToken(s: string)
    ensures Decode(U.PointerToken(s)) == s
    decreases |s|
  {
    if |s| > 0 {
      DecodeUndoesPointerToken(s[1..]);
      var rest := U.PointerToken(s[1..]);
      if s[0] == '~' {
        assert U.PointerToken(s) == "~0" + rest;
      } else if s[0] == '/' {
        assert U.PointerToken(s) == "~1" + rest;
      } else {
        assert U.PointerToken(s) == [s[0]] + rest;
      }
    }
  }

  lemma DecodeExamples()
    ensures Decode("a~1b") == "a/b" && Decode("~0") == "~" && Decode("~01") == "~1"
    ensures Decode("~") == "~" && Decode("~2") == "~2"
  {
  }

  // RFC 6901 §4: `array-index = %x30 / ( %x31-39 *(%x30-39) )`, "0" or digits with no leading zero;
  // that is augur-formal's Utils.CanonicalNat. At most 15 digits, so the index is exact as a
  // JavaScript number (10^15 < 2^53).
  predicate IsArrayIndex(k: string)
  {
    |k| <= 15 && U.CanonicalNat(k)
  }

  lemma ArrayIndexExamples()
    ensures IsArrayIndex("0") && IsArrayIndex("12")
    ensures !IsArrayIndex("") && !IsArrayIndex("01") && !IsArrayIndex("-1") && !IsArrayIndex("1e0")
  {
    assert "1e0"[1] == 'e';
  }

  // The operations an OpenAPI Path Item holds, by their lower-case field names.
  predicate IsMethod(m: string)
  {
    m == "get" || m == "put" || m == "post" || m == "delete" ||
    m == "options" || m == "head" || m == "patch" || m == "trace"
  }

  // A path offered when the one asked for is missing: either holds the other (augur-formal's
  // `Utils.IncludesFrom`, JavaScript's `includes`).
  predicate IsNear(p: string, path: string)
  {
    U.IncludesFrom(p, path, 0) || U.IncludesFrom(path, p, 0)
  }

  // A `$ref` met again while it is still being expanded is a cycle: it stays a ref, marked, so
  // the expansion ends.
  predicate IsCycle(ref: string, open: seq<string>) { ref in open }

  // How a run ends. Bad input (not three arguments, not JSON, not an OpenAPI document, not an HTTP
  // method) exits 2; an operation the document does not hold (no such path, no such method on it)
  // exits 1; the operation found exits 0.
  datatype Outcome = BadArgs | NotJson | NotOpenApi | NotMethod | NoPath | NoMethod | Found

  function ExitCode(o: Outcome): int
  {
    match o
    case BadArgs => 2
    case NotJson => 2
    case NotOpenApi => 2
    case NotMethod => 2
    case NoPath => 1
    case NoMethod => 1
    case Found => 0
  }

  lemma ExitCodeSays(o: Outcome)
    ensures ExitCode(o) == 0 <==> o == Found
    ensures ExitCode(o) == 2 <==> o in {BadArgs, NotJson, NotOpenApi, NotMethod}
  {
  }
}
