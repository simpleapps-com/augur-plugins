// The model of this repo: what makes the augur marketplace valid. Hand-written Dafny, written
// before the code (wiki Proofs). `scripts/rules.ts` is proved with LemmaScript and linked to it
// in `models/links/scripts-rules.dfy`. Nothing is generated from this file.
//
// The rules for the marketplace file, a plugin's folder, and a skill and its command are the specs
// AP-2, AP-3 and AP-4 (`Ap2.dfy` to `Ap4.dfy`); this holds how their files are read, and the
// checks wiki Development lists. Scans are augur-formal's general ones (`Scans`).

include "Library.dfy"

module Marketplace {
  import opened Scans = AugurFormal.Scans
  import F = AugurFormal.Foundation
  import CodeScans = AugurFormal.CodeScans
  import Words = AugurFormal.WordScan
  import U = AugurFormal.Utils
  import UScans = AugurFormal.UtilsScans

  // ---------------------------------------------------------------- characters
  // Text is UTF-16 code units, as in JavaScript (lemmascript.json "javascript-utf16"). The
  // classes are augur-formal's (`Foundation`).

  // ---------------------------------------------------------------- generated files
  // A line of a `.dfy` was added by hand when its generated `.dfy.gen` holds no such line; only
  // those are checked for escapes (wiki Proofs, additions only).
  predicate IsAdded(line: string, generated: seq<string>) { line !in generated }

  // ---------------------------------------------------------------- LemmaScript-files.txt
  // A line names its file in its first word (`line.trim().split(/\s+/)[0]`); JS's trim() and \s
  // are augur-formal's JsSpace (Utils.Trim, Utils.WordEnd). A blank line names "".
  function ListedFile(line: string): string
  {
    var t := U.Trim(line);
    t[..U.WordEnd(t, 0)]
  }

  // The first word read in place: past the leading spaces, to a, the word runs to WordEnd.
  lemma ListedFileInPlace(line: string, a: nat)
    requires a <= |line|
    requires forall k :: 0 <= k < a ==> F.JsSpace(line[k])
    requires a == |line| || !F.JsSpace(line[a])
    ensures ListedFile(line) == line[a..U.WordEnd(line, a)]
  {
    UScans.TrimStartOf(line, a);
    var u := line[a..];
    var k := UScans.TrimEndIsPrefix(u);
    UScans.WordEndInPrefix(u, k, 0);
    UScans.WordEndShift(line, a, 0);
    var w := U.WordEnd(u, 0);
    assert u[..k][..w] == u[..w];
    assert u[..w] == line[a..a + w];
  }

  // ---------------------------------------------------------------- frontmatter
  // A file's frontmatter (`/^---\n([\s\S]*?)\n---/`): the text starts "---\n" and the body runs
  // from 4 to the first "\n---" at or after 4. -1: no frontmatter.
  function FrontmatterEnd(text: string): int
    ensures FrontmatterEnd(text) == -1 || 4 <= FrontmatterEnd(text) <= |text|
  {
    if U.StartsWithAt(text, "---\n", 0) then U.IndexOfFrom(text, "\n---", 4) else -1
  }

  // A field line (`/^([a-zA-Z_-]+):\s*(.*)$/`): one or more key characters, ":", whitespace, then
  // a rest with no line end, which `.` never matches. The colon's index, or -1.
  predicate KeyCode(c: int) { (65 <= c <= 90) || (97 <= c <= 122) || c == 95 || c == 45 }

  function FieldColon(line: string): int
    ensures FieldColon(line) == -1 || 0 < FieldColon(line) < |line|
  {
    var k := Scans.ScanEnd(line, 0, KeyCode);
    if k == 0 || k == |line| || line[k] != ':' then -1
    else if exists j :: U.SpaceRunEnd(line, k + 1) <= j < |line| && F.LineTerminatorCode(line[j] as int) then -1
    else k
  }

  // The value: `.replace(/^["']|["']$/g, "")`, a quote off the start and one off the end, then
  // `trim()`.
  predicate QuoteCode(c: int) { c == 34 || c == 39 }

  function StripQuotes(v: string): string
  {
    var a := if |v| > 0 && QuoteCode(v[0] as int) then 1 else 0;
    var b := if |v| > a && QuoteCode(v[|v| - 1] as int) then |v| - 1 else |v|;
    v[a..b]
  }

  datatype FrontField = FrontField(key: string, value: string)

  function FieldAt(line: string, k: nat): FrontField
    requires k < |line|
  {
    FrontField(line[..k], U.Trim(StripQuotes(line[U.SpaceRunEnd(line, k + 1)..])))
  }

  function FieldsOf(lines: seq<string>): seq<FrontField>
  {
    if |lines| == 0 then []
    else
      (if FieldColon(lines[0]) >= 0 then [FieldAt(lines[0], FieldColon(lines[0]))] else [])
      + FieldsOf(lines[1..])
  }

  // The fields of the body's lines (`body.split("\n")`), in order; the validator keeps the last
  // of a repeated key.
  function FrontmatterFields(text: string): seq<FrontField>
  {
    var e := FrontmatterEnd(text);
    if e < 0 then [] else FieldsOf(U.SplitCodeFrom(text[4..e], 10, 0))
  }

  // ---------------------------------------------------------------- hook files
  // The files a hooks.json runs (`/\$\{CLAUDE_PLUGIN_ROOT\}\/([^"\s]+)/g`): after each
  // "${CLAUDE_PLUGIN_ROOT}/", the run of code units that are neither `"` nor whitespace, when it
  // has at least one. Left to right, never overlapping. Each must exist in the plugin.
  const RootPrefix: string := "${CLAUDE_PLUGIN_ROOT}/"

  predicate PathCode(c: int) { c != 34 && !F.JsSpaceCode(c) }

  function HookFilesFrom(s: string, i: nat): seq<string>
    decreases |s| - i
  {
    if i >= |s| then []
    else
      var start := i + |RootPrefix|;
      if start <= |s| && s[i..start] == RootPrefix && Scans.ScanEnd(s, start, PathCode) > start then
        [s[start..Scans.ScanEnd(s, start, PathCode)]] + HookFilesFrom(s, Scans.ScanEnd(s, start, PathCode))
      else HookFilesFrom(s, i + 1)
  }

  // ---------------------------------------------------------------- Skill("X") in a command
  // A command's prose is its text with code taken out: first each fenced block, "```" to the next
  // "```" (`/```[\s\S]*?```/g`), then each inline span, "`" to the next "`" (`/`[^`]*`/g`); an
  // opening mark with no closing one stays. augur-formal's `Utils.IndexOfFrom` is JS `indexOf`.
  function NoFencesFrom(s: string, i: nat): string
    decreases |s| - i
  {
    if i >= |s| then ""
    else if U.StartsWithAt(s, "```", i) && U.IndexOfFrom(s, "```", i + 3) >= 0 then
      NoFencesFrom(s, U.IndexOfFrom(s, "```", i + 3) + 3)
    else s[i..i + 1] + NoFencesFrom(s, i + 1)
  }

  function NoInlineFrom(s: string, i: nat): string
    decreases |s| - i
  {
    if i >= |s| then ""
    else if s[i] == '`' && U.IndexOfFrom(s, "`", i + 1) >= 0 then
      NoInlineFrom(s, U.IndexOfFrom(s, "`", i + 1) + 1)
    else s[i..i + 1] + NoInlineFrom(s, i + 1)
  }

  function ProseOf(text: string): string { NoInlineFrom(NoFencesFrom(text, 0), 0) }

  // `Skill(`, a quote, one or more code units that are not quotes, a quote, `)`
  // (`/Skill\(["']([^"']+)["']\)/g`): the reference is what the quotes hold. Matches are taken
  // left to right and never overlap. The quoted text is augur-formal's Scans.ScanEnd over
  // NotQuoteCode.
  predicate NotQuoteCode(c: int) { !QuoteCode(c) }

  // Where the reference starting at i ends (its closing quote), or -1.
  function RefEnd(s: string, i: nat): int
  {
    if !(U.StartsWithAt(s, "Skill(", i) && i + 6 < |s| && QuoteCode(s[i + 6] as int)) then -1
    else
      var k := Scans.ScanEnd(s, i + 7, NotQuoteCode);
      if k > i + 7 && k + 1 < |s| && s[k + 1] == ')' then k else -1
  }

  function SkillRefsFrom(s: string, i: nat): seq<string>
    decreases |s| - i
  {
    if i >= |s| then []
    else if RefEnd(s, i) >= 0 then [s[i + 7..RefEnd(s, i)]] + SkillRefsFrom(s, RefEnd(s, i) + 2)
    else SkillRefsFrom(s, i + 1)
  }

  // A reference `plugin:skill` names its second part; a bare name is the skill itself
  // (`ref.split(":")`, the second part, else the first).
  function SkillNameOf(ref: string): string
  {
    var c := U.IndexOfFrom(ref, ":", 0);
    if c < 0 then ref
    else
      var d := U.IndexOfFrom(ref, ":", c + 1);
      if d < 0 then ref[c + 1..] else ref[c + 1..d]
  }

  // ---------------------------------------------------------------- shared blocks
  // A shared block is `<!-- shared:<name> -->`, its text, then the first `<!-- /shared:<name> -->`
  // with the same name (`/<!-- shared:([a-z-]+) -->([\s\S]*?)<!-- \/shared:\1 -->/g`), the name
  // one or more of a-z and -. Blocks are taken left to right and never overlap; an opening tag
  // with no closing one starts no block.
  datatype Shared = Shared(name: string, body: string)

  // The name is augur-formal's Scans.ScanEnd over SharedNameCode.
  predicate SharedNameCode(c: int) { F.LowerAlphaCode(c) || c == 45 }

  // Where the name of an opening tag at i ends (" -->" follows it), or -1.
  function OpenEnd(s: string, i: nat): int
  {
    if !(i + 12 <= |s| && s[i..i + 12] == "<!-- shared:") then -1
    else
      var n := Scans.ScanEnd(s, i + 12, SharedNameCode);
      if n > i + 12 && n + 4 <= |s| && s[n..n + 4] == " -->" then n else -1
  }

  function SharedFrom(s: string, i: nat): seq<Shared>
    decreases |s| - i
  {
    if i >= |s| then []
    else if OpenEnd(s, i) < 0 then SharedFrom(s, i + 1)
    else
      var n := OpenEnd(s, i);
      var name := s[i + 12..n];
      var close := U.IndexOfFrom(s, "<!-- /shared:" + name + " -->", n + 4);
      if close < 0 then SharedFrom(s, i + 1)
      else [Shared(name, s[n + 4..close])] + SharedFrom(s, close + 13 + |name| + 4)
  }

  // A marker is `<!--`, any JavaScript whitespace, an optional `/`, then `shared:`
  // (`/<!--\s*\/?shared:/g`). AP-4-14 judges the count. The whitespace is augur-formal's Utils.SpaceRunEnd.

  // Where a marker at i ends, or -1.
  function MarkerEnd(s: string, i: nat): int
  {
    if !(i + 4 <= |s| && s[i..i + 4] == "<!--") then -1
    else
      var j := U.SpaceRunEnd(s, i + 4);
      var k := if j < |s| && s[j] == '/' then j + 1 else j;
      if k + 7 <= |s| && s[k..k + 7] == "shared:" then k + 7 else -1
  }

  function MarkerCountFrom(s: string, i: nat): nat
    decreases |s| - i
  {
    if i >= |s| then 0
    else if MarkerEnd(s, i) < 0 then MarkerCountFrom(s, i + 1)
    else 1 + MarkerCountFrom(s, MarkerEnd(s, i))
  }

  // ---------------------------------------------------------------- proofs
  // Hand-written Dafny MUST NOT escape the proof (wiki Proofs, "No escapes"): a line escapes it
  // when its code holds `assume`, `expect`, `{:axiom}`, `{:verify false}` or `{:trusted}`. Both
  // halves are augur-formal's, included through `Library.dfy`: `CodePart` cuts the `//` comment and
  // blanks string and character literals, and `Trusted` is the regex the validator used,
  // `/\bassume\b|\{:axiom\}|\{:verify false\}|\{:trusted\}|\bexpect\b/`.
  predicate EscapesProof(line: string)
  {
    CodeScans.Trusted(CodeScans.CodePart(line))
  }

  // A construct in code escapes; the same word in a string literal does not.
  lemma EscapesProofExamples()
    ensures EscapesProof("assume")
    ensures !EscapesProof("f(\"assume\")")
  {
    assert CodeScans.CodeFrom("assume", 6, false) == "";
    assert CodeScans.CodeFrom("assume", 1, false) == "ssume";
    assert CodeScans.CodePart("assume") == "assume";
    assert Words.WordAt("assume", "assume", 0);
    CodeScans.ALiteralIsNotCode();
  }
}
