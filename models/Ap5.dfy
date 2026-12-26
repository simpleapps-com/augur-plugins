// The model of AP-5, "The wiki and the README" (specs/AP-5.md; GH109). R<n> is rule AP-5-<n>, over the
// facts `scripts/page-facts.ts` gathers; its parameters are the keys of the rule's JSON examples. Two things are generated from this file
// (`pnpm run specs`): the examples' lemmas, Ap5Examples.dfy, and the JavaScript the checker calls,
// specs/ap5.cjs.

include "Library.dfy"

module AP5 {
  import Lists = AugurFormal.Lists
  import U = AugurFormal.Utils

  predicate R1(linked: seq<string>, there: seq<string>)
  {
    forall k :: 0 <= k < |linked| ==> linked[k] in there
  }

  // However many links a page has, one that leads nowhere is found.
  lemma ADeadLinkIsFound(target: string, linked: seq<string>, there: seq<string>)
    requires target in linked && target !in there
    ensures !R1(linked, there)
  {
  }

  predicate R2(pages: seq<string>, listed: seq<string>)
  {
    forall k :: 0 <= k < |pages| ==> pages[k] in listed
  }

  lemma APageLeftOutIsFound(page: string, pages: seq<string>, listed: seq<string>)
    requires page in pages && page !in listed
    ensures !R2(pages, listed)
  {
  }

  predicate R3(words: int, recorded: int) { words <= recorded }

  // The numbers of the lines that hold a banned string.
  predicate R4(lines: seq<int>) { |lines| == 0 }

  // 1.3 tokens a word, in whole numbers.
  predicate R5(words: int, budget: int) { words * 13 <= budget * 10 }

  predicate R6(budget: int, usual: int, reason: string)
  {
    budget <= usual || !U.Blank(reason)
  }

  lemma ARaiseWithNoReasonIsFound(budget: int, usual: int, reason: string)
    requires budget > usual && U.Blank(reason)
    ensures !R6(budget, usual, reason)
  {
  }

  predicate R7(required: seq<string>, names: seq<string>)
  {
    forall k :: 0 <= k < |required| ==> required[k] in names
  }

  lemma AMissingPageIsFound(page: string, required: seq<string>, names: seq<string>)
    requires page in required && page !in names
    ensures !R7(required, names)
  {
  }

  // A setting is its page, a space and its key.
  predicate R8(settings: seq<string>, known: seq<string>)
  {
    (forall k :: 0 <= k < |settings| ==> settings[k] in known) && Lists.Distinct(settings)
  }

  lemma AnUnknownSettingIsFound(setting: string, settings: seq<string>, known: seq<string>)
    requires setting in settings && setting !in known
    ensures !R8(settings, known)
  {
  }

  lemma ASettingGivenTwiceIsFound(a: nat, b: nat, settings: seq<string>, known: seq<string>)
    requires a < b < |settings| && settings[a] == settings[b]
    ensures !R8(settings, known)
  {
  }

  predicate R9(settings: seq<string>)
  {
    "Deployment repo-release" in settings &&
    "Deployment repo-deploy" in settings &&
    "Development code-checks" in settings
  }

  predicate R12(lines: int) { lines <= 3 }

  // ---------------------------------------------------------------- the proof of each rule
  // `R<n>Steps` proves that rule's examples, where the prover needs a step named.

  lemma R1Steps()
    ensures !R1(["Plugin-Format#versions"], ["Plugin-Format", "Plugin-Format#versioning"])
    ensures !R1(["Mods"], [])
    ensures !R1(["mods"], ["Mods"])
    ensures !R1(["Mods", "specs/AP-99.md"], ["Mods", "specs/AP-2.md"])
  {
    assert ["Plugin-Format#versions"][0] == "Plugin-Format#versions";
    assert ["Mods"][0] == "Mods";
    assert ["mods"][0] == "mods";
    assert "mods"[0] != "Mods"[0];
    assert ["Mods", "specs/AP-99.md"][1] == "specs/AP-99.md";
  }

  lemma R2Steps()
    ensures !R2(["Home", "Mods", "Proofs"], ["Home", "Mods"])
    ensures !R2(["Home"], [])
  {
    assert ["Home", "Mods", "Proofs"][2] == "Proofs";
    assert ["Home"][0] == "Home";
  }

  lemma R6Steps()
    ensures R6(25000, 20000, "A large integration catalogue needs the room")
  {
    var reason := "A large integration catalogue needs the room";
    assert reason[0] == 'A' && reason[|reason| - 1] == 'm';
    assert U.TrimStart(reason) == reason;
    assert U.Trim(reason) == reason;
  }

  lemma R7Steps()
    ensures !R7(["Home", "_Sidebar", "Deployment", "Testing"], ["Deployment", "Home", "_Sidebar"])
    ensures !R7(["Home"], ["home"])
  {
    assert ["Home", "_Sidebar", "Deployment", "Testing"][3] == "Testing";
    assert ["Home"][0] == "Home";
    assert "Home"[0] != "home"[0];
  }

  lemma R8Steps()
    ensures !R8(["Development repo-merge"], ["Deployment repo-merge", "Development code-checks"])
    ensures !R8(["Deployment repo-merg"], ["Deployment repo-merge"])
    ensures !R8(["Deployment repo-merge", "Deployment repo-merge"], ["Deployment repo-merge"])
  {
    assert "Development repo-merge"[3] != "Deployment repo-merge"[3];
    assert "Development repo-merge"[12] != "Development code-checks"[12];
    assert ["Development repo-merge"][0] == "Development repo-merge";
    assert ["Deployment repo-merg"][0] == "Deployment repo-merg";
    var twice := ["Deployment repo-merge", "Deployment repo-merge"];
    assert twice[0] == twice[1];
  }
}
