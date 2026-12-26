// The model of AP-6, "The agent's instructions" (specs/AP-6.md; GH109). R<n> is rule AP-6-<n>, over
// the facts `scripts/instruction-facts.ts` gathers; its parameters are the keys of the rule's JSON
// examples. Two things are generated
// from this file (`pnpm run specs`): the examples' lemmas, Ap6Examples.dfy, and the JavaScript the
// checker calls, specs/ap6.cjs.

include "Library.dfy"

module AP6 {
  import F = AugurFormal.Foundation
  import SemVer = AugurFormal.SemVer
  import U = AugurFormal.Utils

  predicate R1(lines: int) { lines < 200 }

  predicate R2(linked: seq<string>) { "Home" in linked && "_Sidebar" in linked }

  predicate R3(linked: seq<string>, there: seq<string>)
  {
    forall k :: 0 <= k < |linked| ==> linked[k] in there
  }

  lemma ADeadPointerIsFound(target: string, linked: seq<string>, there: seq<string>)
    requires target in linked && target !in there
    ensures !R3(linked, there)
  {
  }

  // Fingerprints of the two texts.
  predicate R4(copy: string, core: string) { copy == core }

  predicate R5(rules: seq<string>)
  {
    "bash-simplicity" in rules &&
    "git-safety" in rules &&
    "lessons" in rules &&
    "no-memory" in rules &&
    "subagent-briefing" in rules &&
    "verify-before-asserting" in rules &&
    "work-habits" in rules
  }

  predicate R6(fields: seq<string>) { forall k :: 0 <= k < |fields| ==> fields[k] == "paths" }

  lemma AnotherFieldIsFound(field: string, fields: seq<string>)
    requires field in fields && field != "paths"
    ensures !R6(fields)
  {
  }

  predicate R7(patterns: seq<string>)
  {
    forall k :: 0 <= k < |patterns| ==> U.StartsWithAt(patterns[k], "**/", 0)
  }

  lemma APatternFromOneFolderIsFound(pattern: string, patterns: seq<string>)
    requires pattern in patterns && !U.StartsWithAt(pattern, "**/", 0)
    ensures !R7(patterns)
  {
  }

  predicate R8(words: int) { words <= 300 }

  predicate R9(agents: bool, imported: bool) { agents ==> imported }

  predicate OfOneMachine(word: string)
  {
    U.StartsWithAt(word, "/Users/", 0) || U.StartsWithAt(word, "/home/", 0)
  }

  // A CalVer, YYYY.M.N with no leading zeros, is a SemVer too.
  predicate R12(words: seq<string>)
  {
    forall k :: 0 <= k < |words| ==> !SemVer.IsSemVer(words[k]) && !OfOneMachine(words[k])
  }

  lemma AVersionIsFound(version: string, words: seq<string>)
    requires version in words && SemVer.IsSemVer(version)
    ensures !R12(words)
  {
  }

  // The numbers of the lines that hold a banned string.
  predicate R13(lines: seq<int>) { |lines| == 0 }

  const SoftWords: seq<string> :=
    ["prefer", "try to", "ideally", "consider", "if possible", "as needed", "avoid"]

  predicate R17(words: seq<string>) { forall k :: 0 <= k < |words| ==> words[k] !in SoftWords }

  lemma ASoftWordIsFound(word: string, words: seq<string>)
    requires word in words && word in SoftWords
    ensures !R17(words)
  {
  }

  // How many key words, whys and dates a lesson has.
  predicate R14(rules: int, whys: int, dates: int) { rules >= 1 && whys == 1 && dates >= 1 }

  // ---------------------------------------------------------------- the proof of each rule
  // `R<n>Steps` proves that rule's examples, where the prover needs a step named.

  lemma R2Steps()
    ensures R2(["Home", "_Sidebar"]) && R2(["_Sidebar", "Mods", "Home"])
  {
    assert ["Home", "_Sidebar"][0] == "Home" && ["Home", "_Sidebar"][1] == "_Sidebar";
    var linked := ["_Sidebar", "Mods", "Home"];
    assert linked[0] == "_Sidebar" && linked[2] == "Home";
  }

  lemma R3Steps()
    ensures !R3(["wiki/Proofs.md#rule"], [])
    ensures !R3(["wiki/A.md", "wiki/B.md"], ["wiki/A.md"])
  {
    assert ["wiki/Proofs.md#rule"][0] == "wiki/Proofs.md#rule";
    assert ["wiki/A.md", "wiki/B.md"][1] == "wiki/B.md";
    assert "wiki/B.md"[5] != "wiki/A.md"[5];
  }

  lemma R5Steps()
    ensures R5(["bash-simplicity", "git-safety", "lessons", "no-memory", "project",
                "subagent-briefing", "verify-before-asserting", "work-habits"])
  {
    var rules := ["bash-simplicity", "git-safety", "lessons", "no-memory", "project",
                  "subagent-briefing", "verify-before-asserting", "work-habits"];
    assert rules[0] == "bash-simplicity" && rules[1] == "git-safety" && rules[2] == "lessons";
    assert rules[3] == "no-memory" && rules[5] == "subagent-briefing";
    assert rules[6] == "verify-before-asserting" && rules[7] == "work-habits";
  }

  lemma R6Steps()
    ensures !R6(["path"]) && !R6(["paths", "globs"])
  {
    assert ["path"][0] == "path";
    assert ["paths", "globs"][1] == "globs";
  }

  lemma R7Steps()
    ensures R7(["**/models/**"])
    ensures !R7(["models/**"]) && !R7(["**/models/**", "scripts/*.ts"]) && !R7(["*"])
  {
    assert "**/models/**"[0..3] == "**/";
    assert ["models/**"][0][0] == 'm';
    assert "models/**"[0..3][0] == 'm';
    assert ["**/models/**", "scripts/*.ts"][1] == "scripts/*.ts";
    assert "scripts/*.ts"[0..3][0] == 's';
    assert ["*"][0] == "*";
  }

  lemma R12Steps()
    ensures R12(["2026-12-24", "plugins/repo", "2119"])
    ensures !R12(["plugins/repo", "1.4.0"]) && !R12(["2026.12.1"])
    ensures !R12(["/Users/me/repo"]) && !R12(["/home/me/repo"])
  {
    assert "2026-12-24"[0..7][0] == '2' && "2026-12-24"[0..6][0] == '2';
    assert "plugins/repo"[0..7][0] == 'p' && "plugins/repo"[0..6][0] == 'p';
    // A version is written back from its parts with dots between them
    forall word | word in ["2026-12-24", "plugins/repo", "2119"] ensures !SemVer.IsSemVer(word) {
      if SemVer.IsSemVer(word) {
        SemVer.ParsePrintsBack(word);
        assert word[|F.Decimal(SemVer.Parse(word).value.core.major)|] == '.';
      }
    }
    SemVer.ReadsAs("1.4.0", SemVer.Version(SemVer.Core(1, 4, 0), [], []));
    assert F.Decimal(20) == "20" && F.Decimal(202) == "202" && F.Decimal(2026) == "2026";
    SemVer.ReadsAs("2026.12.1", SemVer.Version(SemVer.Core(2026, 12, 1), [], []));
    assert ["plugins/repo", "1.4.0"][1] == "1.4.0";
    assert ["2026.12.1"][0] == "2026.12.1";
    assert "/Users/me/repo"[0..7] == "/Users/" && ["/Users/me/repo"][0] == "/Users/me/repo";
    assert "/home/me/repo"[0..6] == "/home/" && ["/home/me/repo"][0] == "/home/me/repo";
  }

  lemma R17Steps()
    ensures R17(["must", "verify"])
    ensures !R17(["try", "to", "verify", "try to", "to verify"])
    ensures !R17(["prefer"]) && !R17(["avoid"])
  {
    assert SoftWords[1] == "try to" && SoftWords[0] == "prefer" && SoftWords[6] == "avoid";
    assert ["try", "to", "verify", "try to", "to verify"][3] == "try to";
    assert ["prefer"][0] == "prefer" && ["avoid"][0] == "avoid";
    assert forall w :: w in SoftWords ==> w[0] != 'm' && w[0] != 'v';
  }
}
