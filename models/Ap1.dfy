// The model of AP-1, "What an AP spec is" (specs/AP-1.md; GH109 c1, c10). R<n> is rule AP-1-<n>, over
// the facts `scripts/specs.ts` gathers; its parameters are the keys of the rule's JSON examples. A
// rule that only a person can check (6, 7) has no predicate. AP-1 extends SPD-1, whose rules are in
// Spd1.dfy and are not repeated here. Two things are generated from this file (`pnpm run specs`):
// the examples' lemmas, Ap1Examples.dfy, and the JavaScript the checker calls, specs/ap1.cjs.

include "Library.dfy"

module AP1 {
  import CalVer = AugurFormal.CalVer
  import U = AugurFormal.Utils

  predicate R1(version: string) { CalVer.IsCalVer(version) }

  const Prefix: string := "AP-"

  predicate R2(id: string) { U.StartsWithAt(id, Prefix, 0) }

  predicate R3(proved: seq<string>, given: seq<string>)
  {
    forall k :: 0 <= k < |proved| ==> proved[k] in given
  }

  // However many rules are given facts, one that is not is found.
  lemma ARuleLeftOutIsFound(id: string, proved: seq<string>, given: seq<string>)
    requires id in proved && id !in given
    ensures !R3(proved, given)
  {
  }

  predicate R4(heldTo: seq<string>) { "SPD-1" in heldTo && "AP-1" in heldTo }

  lemma NeitherAloneIsEnough()
    ensures !R4(["SPD-1"]) && !R4(["AP-1"])
  {
  }

  predicate R5(recorded: string, current: string) { recorded == current }

  predicate R8(cited: seq<string>, inUse: seq<string>)
  {
    forall k :: 0 <= k < |cited| ==> cited[k] in inUse
  }

  // However many ids a page cites, one that is no rule's is found.
  lemma AnIdOfNoRuleIsFound(id: string, cited: seq<string>, inUse: seq<string>)
    requires id in cited && id !in inUse
    ensures !R8(cited, inUse)
  {
  }

  // ---------------------------------------------------------------- the proof of each rule
  // `R<n>Steps` proves that rule's examples, where the prover needs a step named.

  lemma R2Steps()
    ensures R2("AP-1") && !R2("APX-1") && !R2("SPD-1") && !R2("")
  {
    assert "AP-1"[0..3] == Prefix;
    assert "APX-1"[0..3][2] != Prefix[2];
    assert "SPD-1"[0..3][0] != Prefix[0];
  }

  lemma R3Steps()
    ensures !R3(["AP-1-1", "AP-1-2"], ["AP-1-1"])
  {
    assert ["AP-1-1", "AP-1-2"][1] == "AP-1-2";
  }

  lemma R8Steps()
    ensures !R8(["AP-2-4", "AP-2-40"], ["AP-2-4", "AP-2-5"])
    ensures !R8(["AP-2-4"], [])
  {
    assert ["AP-2-4", "AP-2-40"][1] == "AP-2-40";
    assert ["AP-2-4"][0] == "AP-2-4";
  }
}
