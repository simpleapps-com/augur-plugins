// The model of this repo: what makes the augur marketplace valid. Hand-written Dafny, written
// before the code (wiki Proofs). `scripts/rules.ts` is proved with LemmaScript and linked to it
// in `models/links/scripts-rules.dfy`. Nothing is generated from this file.
//
// Each rule's source of truth: wiki Plugin-Format (versions, connectors) and Skill-Authoring
// (skill frontmatter), which in turn cite Anthropic's docs. Scans are augur-formal's general ones
// (`Scans`).

include "Library.dfy"

module Marketplace {
  import opened Scans = AugurFormal.Scans
  import F = AugurFormal.Foundation
  import Values = AugurFormal.Values
  import CodeScans = AugurFormal.CodeScans
  import Words = AugurFormal.WordScan
  import U = AugurFormal.Utils
  import UScans = AugurFormal.UtilsScans
  import UTexts = AugurFormal.UtilsTextFacts

  // ---------------------------------------------------------------- characters
  // Text is UTF-16 code units, as in JavaScript (lemmascript.json "javascript-utf16"). The
  // classes are augur-formal's (`Foundation`); only the marketplace's own combinations live here.

  predicate NameCode(c: int) { F.LowerAlphaCode(c) || F.DigitCode(c) || c == 45 }  // a-z, 0-9, -
  predicate NonSpaceCode(c: int) { c != 32 }                                       // not a space

  // ---------------------------------------------------------------- CalVer
  // A plugin's version, `YYYY.M.seq`, is augur-formal's `Values.IsCalVer`: a four-digit year, a
  // month 1 to 12 and a release number at least 1, none with a leading zero (the platform's rule).

  // Every version shipped so far is one, and a zero-padded month is not.
  lemma ShippedVersionsAreCalVer()
    ensures Values.IsCalVer("2026.11.1") && Values.IsCalVer("2026.11.2")
    ensures !Values.IsCalVer("2026.01.1") && !Values.IsCalVer("2026.13.1")
    ensures !Values.IsCalVer("2026.11.0")
  {
    assert Values.YearText("2026");
    assert "2026.01.1"[5..7] == "01" && "2026.01.1"[6] != '.';
  }

  // ---------------------------------------------------------------- skills
  // claude.ai accepts only these SKILL.md frontmatter keys; any other is a hard error there.

  predicate IsSkillKey(k: string)
  {
    k == "name" || k == "description" || k == "license" ||
    k == "compatibility" || k == "metadata" || k == "allowed-tools"
  }

  // A skill name: 1 to 64 characters, a lowercase letter first, then a-z, 0-9 and hyphens.
  predicate IsSkillName(n: string)
  {
    1 <= |n| <= 64 && F.LowerAlphaCode(n[0] as int) &&
    forall k :: 1 <= k < |n| ==> NameCode(n[k] as int)
  }

  // Anthropic reserves these words: a skill name MUST NOT contain them (augur-formal's
  // `Utils.IncludesFrom`, JavaScript's `includes`).
  predicate IsReservedName(n: string)
  {
    U.IncludesFrom(n, "anthropic", 0) || U.IncludesFrom(n, "claude", 0)
  }

  const MaxDescription: nat := 1024

  predicate DescriptionFits(length: nat)
  {
    length <= MaxDescription
  }

  // The 5K-token budget, measured in words (1 token is about 0.75 words): over 3,750 fails,
  // over 3,375 (90%) warns.
  datatype Budget = Fits | Near | Over

  function BudgetOf(words: nat): Budget
  {
    if words > 3750 then Over else if words > 3375 then Near else Fits
  }

  // The words a SKILL.md holds, which BudgetOf judges: maximal runs of code units that are not
  // JavaScript whitespace (augur-formal's `Foundation.JsSpaceCode`), as
  // `text.split(/\s+/).filter(Boolean).length` counts them. From i, `inWord` when i continues one.
  function WordsFrom(s: string, i: nat, inWord: bool): nat
    decreases |s| - i
  {
    if i >= |s| then 0
    else if F.JsSpaceCode(s[i] as int) then WordsFrom(s, i + 1, false)
    else (if inWord then 0 else 1) + WordsFrom(s, i + 1, true)
  }

  function WordCount(s: string): nat { WordsFrom(s, 0, false) }

  lemma WordCountExamples()
    ensures WordCount("") == 0 && WordCount("  ") == 0 && WordCount("a") == 1
    ensures WordCount(" a  b\nc ") == 3
  {
  }

  // CLAUDE.md against Claude Code's 200-line limit: over 200 fails, over 180 warns.
  function ClaudeMdFit(lines: nat): Budget
  {
    if lines > 200 then Over else if lines > 180 then Near else Fits
  }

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
  // (`/<!--\s*\/?shared:/g`). Every marker must belong to a block: the markers are twice the
  // blocks. The whitespace is augur-formal's Utils.SpaceRunEnd.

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

  predicate MarkersPaired(s: string) { MarkerCountFrom(s, 0) == 2 * |SharedFrom(s, 0)| }

  // ---------------------------------------------------------------- connectors
  // A connector URL is a SimpleApps service, `https://<label>.augur-mcp.com/...` (the label one or
  // more of a-z, 0-9, -), or a vendor's own MCP server, named here by a fixed prefix: its origin
  // and `/` (GH64, the owner, 2026-11-25: "allow named vendor hosts"). Only Semrush so far.

  const Scheme: string := "https://"
  const Domain: string := ".augur-mcp.com/"
  const SemrushRoot: string := "https://mcp.semrush.com/"

  // The host label starts at 8 and ends where the scan for label characters stops.
  predicate IsAugurUrl(u: string)
  {
    U.StartsWithAt(u, Scheme, 0) && |u| >= 8 &&
    var j := ScanEnd(u, 8, NameCode);
    j > 8 && U.StartsWithAt(u, Domain, j)
  }

  // A named vendor host: the URL starts with its root, trailing `/` included, so a longer host
  // (`mcp.semrush.com.example.io`) never matches.
  predicate IsVendorUrl(u: string)
  {
    U.StartsWithAt(u, SemrushRoot, 0)
  }

  predicate IsConnectorUrl(u: string)
  {
    IsAugurUrl(u) || IsVendorUrl(u)
  }

  // The shipped connectors pass, and lookalike domains do not.
  lemma ShippedConnectorsPass()
    ensures IsConnectorUrl("https://intelligence.augur-mcp.com/mcp")
    ensures IsConnectorUrl("https://mcp.semrush.com/v2/mcp")
    ensures !IsConnectorUrl("https://augur-mcp.com/mcp")
    ensures !IsConnectorUrl("https://evil.example.com/.augur-mcp.com/")
    ensures !IsConnectorUrl("https://mcp.semrush.com.example.io/mcp")
  {
    var u := "https://intelligence.augur-mcp.com/mcp";
    ScanEndIs(u, 8, 20, NameCode);
    var s := "https://mcp.semrush.com/v2/mcp";
    assert s[..|SemrushRoot|] == SemrushRoot;
    var v := "https://augur-mcp.com/mcp";
    ScanEndIs(v, 8, 17, NameCode);
    assert v[..|SemrushRoot|] != SemrushRoot by { assert v[8] != SemrushRoot[8]; }
    var w := "https://evil.example.com/.augur-mcp.com/";
    ScanEndIs(w, 8, 12, NameCode);
    assert w[12..27] != Domain by { assert w[13] != Domain[1]; }
    assert w[..|SemrushRoot|] != SemrushRoot by { assert w[8] != SemrushRoot[8]; }
    var x := "https://mcp.semrush.com.example.io/mcp";
    ScanEndIs(x, 8, 11, NameCode);
    assert x[11..26] != Domain by { assert x[12] != Domain[1]; }
    assert x[..|SemrushRoot|] != SemrushRoot by { assert x[23] != SemrushRoot[23]; }
  }

  // ---------------------------------------------------------------- help (every skill and command)
  // Every skill MUST answer `help` with how it is used (the owner, 2026-11-25, "all of them
  // every one"). A SKILL.md says how in the shared Help block: its opening marker, then the
  // `## Help` heading on the next line. The shared-block check (validate.ts) keeps every copy's
  // text identical, so a hand-written `## Help` without the marker fails here.
  const HelpHeading: string := "<!-- shared:help -->\n## Help\n"

  predicate HasHelpSection(text: string) { U.IncludesFrom(text, HelpHeading, 0) }

  // A command's `argument-hint` lists `help`: `[a | b | help]`, or `[help]` for a command with no
  // other subcommand (a mod's). Where it sits in the hint is not checked.
  const HelpHint: string := " | help]"
  const HelpAlone: string := "[help]"

  predicate HintListsHelp(hint: string) { U.IncludesFrom(hint, HelpHint, 0) || U.IncludesFrom(hint, HelpAlone, 0) }

  lemma HelpExamples()
    ensures HasHelpSection("# Repo\n" + HelpHeading + "\nHow it is used.")
    ensures HintListsHelp("[write | audit | help]")
    ensures HintListsHelp(HelpAlone)
    ensures !HintListsHelp("[help")
    ensures !HasHelpSection("## Help")
  {
    var s := "# Repo\n" + HelpHeading + "\nHow it is used.";
    assert s[7..7 + |HelpHeading|] == HelpHeading && U.StartsWithAt(s, HelpHeading, 7);
    var h := "[write | audit | help]";
    assert h[14..14 + |HelpHint|] == HelpHint && U.StartsWithAt(h, HelpHint, 14);
    assert U.StartsWithAt(HelpAlone, HelpAlone, 0);
    UTexts.IncludesFromStep("[help", HelpHint, 0);
    UTexts.IncludesFromStep("[help", HelpAlone, 0);
    UTexts.IncludesFromStep("## Help", HelpHeading, 0);
  }

  // ---------------------------------------------------------------- commands
  // A command that shares a skill's name replaces the skill's description in Claude's listing, so
  // its `description` MUST be the skill's, word for word (wiki Skill-Authoring).
  predicate SameDescription(command: string, skill: string) { command == skill }

  lemma SameDescriptionExamples()
    ensures SameDescription("Ships code.", "Ships code.")
    ensures !SameDescription("Ships code", "Ships code.")
  {
  }

  // ---------------------------------------------------------------- LSP plugins (GH36)
  // A plugin's .lsp.json ships to every installer, so no key in it may hold a secret: an
  // Intelephense licence, in either spelling (the server reads its own licence file instead).
  predicate IsSecretKey(k: string) { k == "licenceKey" || k == "licenseKey" }

  lemma SecretKeyExamples()
    ensures IsSecretKey("licenceKey") && IsSecretKey("licenseKey")
    ensures !IsSecretKey("maxMemory") && !IsSecretKey("licence") && !IsSecretKey("LicenceKey")
  {
  }

  // An LSP server's command is a binary: no spaces, unless it is an absolute path (Claude Code's
  // rule: "No spaces unless the value starts with `/`"), and never empty. "No spaces" is the scan
  // for non-space code units reaching the end.
  predicate IsLspCommand(c: string)
  {
    |c| > 0 && (c[0] as int == 47 || ScanEnd(c, 0, NonSpaceCode) == |c|)
  }

  lemma LspCommandExamples()
    ensures IsLspCommand("intelephense")
    ensures IsLspCommand("/opt/my tools/intelephense")
    ensures !IsLspCommand("intelephense --stdio")
    ensures !IsLspCommand("")
  {
    ScanEndIs("intelephense", 0, 12, NonSpaceCode);
    ScanEndIs("intelephense --stdio", 0, 12, NonSpaceCode);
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
