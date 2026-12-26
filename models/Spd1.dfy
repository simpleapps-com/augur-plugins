// The model of SPD-1, "What a spec is" (plugins/augur-build/skills/spec-proven-design/specs/SPD-1.md;
// GH108). R<n> is rule SPD-1-<n>, over the facts a checker reads; its parameters are the keys of the
// rule's JSON examples. A rule that only a person can check (26, 29) has no predicate.
// `R<n>Steps`, where there is one, proves that rule's examples, which need steps named. Two things are generated from this file (`pnpm run specs`): the examples' lemmas,
// Spd1Examples.dfy, and the JavaScript the skill's checker calls. The skill ships a copy.

include "Library.dfy"

module SPD1 {
  import B = AugurFormal.Bcp14
  import CalVer = AugurFormal.CalVer
  import D = AugurFormal.Digits
  import F = AugurFormal.Foundation
  import Fm = AugurFormal.Frontmatter
  import Lists = AugurFormal.Lists
  import Scans = AugurFormal.Scans
  import Sq = AugurFormal.Sequences
  import T = AugurFormal.Timestamps
  import Texts = AugurFormal.TextForms
  import U = AugurFormal.Utils
  import Scan2 = AugurFormal.UtilsScans
  import Segments = AugurFormal.UtilsSegments
  import Ids = AugurFormal.UtilsIdText

  // ---------------------------------------------------------------- the rules

  predicate R1(fileName: string, frontMatter: bool)
  {
    U.EndsWith(fileName, ".md") && frontMatter
  }

  // A prefix is one part or more, with a hyphen between two. A part is capital letters and digits, a
  // letter first; the number has no leading zero.
  predicate PrefixCode(c: int) { 65 <= c <= 90 || F.DigitCode(c) }

  predicate PartStarts(id: string, at: nat) { at < |id| && 65 <= id[at] as int <= 90 }

  predicate NumberFollows(id: string, at: nat)
  {
    at < |id| && id[at] == '-' && IsRuleNumber(id[at + 1..])
  }

  predicate IsSpecId(id: string) { PartsThenNumber(id, 0) }

  // From `at` on: a part, then the number or a further part.
  predicate PartsThenNumber(id: string, at: nat)
    decreases |id| - at
  {
    PartStarts(id, at) &&
    var h := Scans.ScanEnd(id, at, PrefixCode);
    NumberFollows(id, h) || (h < |id| && id[h] == '-' && PartsThenNumber(id, h + 1))
  }

  // At most 15 digits, so a JavaScript number holds it exactly.
  predicate IsRuleNumber(s: string) { Ids.IdText(s) && |s| <= 15 }

  predicate R2(id: string, fileName: string)
  {
    IsSpecId(id) && fileName == id + ".md"
  }

  predicate R3(version: string) { !U.Blank(version) }

  predicate R4(version: string) { CalVer.IsCalVer(version) }

  predicate R5(updatedAt: string) { T.IsDateTime(updatedAt) }

  predicate R6(status: string) { status == "draft" || status == "approved" || status == "retired" }

  // A retired spec is kept to be read. Its rules judge nothing, and it depends on no other. Any
  // other status, a misspelt one included, leaves the spec in force.
  predicate InForce(status: string) { status != "retired" }

  predicate R7(numbers: seq<int>)
  {
    (forall k :: 0 <= k < |numbers| ==> numbers[k] >= 1) && Lists.Distinct(numbers)
  }

  predicate R8(before: seq<int>, retiredBefore: seq<int>, now: seq<int>, retiredNow: seq<int>)
  {
    (forall k :: 0 <= k < |before| ==> before[k] in now) &&
    (forall k :: 0 <= k < |retiredBefore| ==> retiredBefore[k] in retiredNow)
  }

  predicate R9(text: string) { |B.KeywordsOfText(text)| == 1 }

  predicate R10(good: int, broken: int) { good >= 1 && broken >= 1 }

  predicate R11(sections: seq<string>, listed: seq<string>, known: seq<string>)
  {
    "examples" in sections && "bugs" in sections && "excuses" in sections &&
    forall k :: 0 <= k < |listed| ==> listed[k] in known
  }

  predicate R12(status: string, dependencies: seq<string>)
  {
    status == "approved" ==>
      forall k :: 0 <= k < |dependencies| ==> dependencies[k] == "approved"
  }

  predicate R13(status: string, named: seq<string>, current: seq<string>)
  {
    InForce(status) ==> named == current
  }

  predicate R14(changed: bool, before: string, now: string) { changed ==> before != now }

  predicate R15(status: string, approvedBy: string, onlyVersionsChanged: bool)
  {
    status == "approved" ==> approvedBy == "person" || (approvedBy == "tool" && onlyVersionsChanged)
  }

  predicate R16(reasons: seq<string>) { forall k :: 0 <= k < |reasons| ==> !U.Blank(reasons[k]) }

  predicate R17(retired: bool, good: int, broken: int) { retired || R10(good, broken) }

  predicate R18(level: string, met: bool, excused: bool, verdict: string)
  {
    verdict == VerdictFor(level, met, excused)
  }

  predicate R19(status: string, approvedBy: string) { !InForce(status) ==> approvedBy == "person" }

  predicate R20(statusBefore: string, before: string, status: string, now: string)
  {
    !InForce(statusBefore) && InForce(status) ==> status == "draft" && before != now
  }

  predicate R21(spdSpecs: seq<string>, heldTo: seq<string>)
  {
    forall k :: 0 <= k < |spdSpecs| ==> spdSpecs[k] in heldTo
  }

  predicate R22(excused: seq<string>) { forall k :: 0 <= k < |excused| ==> Excusable(excused[k]) }

  predicate R23(name: string) { !U.Blank(name) }

  predicate R24(reason: string) { !U.Blank(reason) }

  predicate R25(appliesTo: string) { !U.Blank(appliesTo) }

  // A proof still to be written will do in a draft only. Review is no proof, so it is no parameter.
  predicate R27(status: string, proof: string, planned: string)
  {
    status == "retired" || !U.Blank(proof) || (status == "draft" && !U.Blank(planned))
  }

  predicate R28(proof: string, planned: string, review: string)
  {
    !U.Blank(proof) || !U.Blank(planned) ==> !U.Blank(review)
  }

  // `cited` are the specs of the rules that this spec's own rules cite.
  predicate R29(cited: seq<string>, dependsOn: seq<string>)
  {
    forall k :: 0 <= k < |cited| ==> cited[k] in dependsOn
  }

  lemma ADependencyLeftOutIsFound(id: string, cited: seq<string>, dependsOn: seq<string>)
    requires id in cited && id !in dependsOn
    ensures !R29(cited, dependsOn)
  {
  }

  // `dependsOn[k]` holds the ids that `ids[k]` depends on.
  predicate R30(ids: seq<string>, dependsOn: seq<seq<string>>)
  {
    var cleared := Cleared(ids, dependsOn, |AllOf(ids)|);
    forall k :: 0 <= k < |ids| ==> ids[k] in cleared
  }

  const IssueWord: string := "issue "

  predicate R31(settled: string, excused: bool)
  {
    settled == "fixed" || settled == "spec corrected" || (settled == "excused" && excused) ||
    (U.StartsWithAt(settled, IssueWord, 0) && !U.Blank(settled[|IssueWord|..]))
  }

  predicate R32(statusBefore: string, status: string)
  {
    statusBefore == "approved" ==> status == "approved" || !InForce(status)
  }

  predicate R33(index: seq<string>, current: seq<string>) { index == current }

  // `readOn[k]` is the day `listed[k]` was last read. `changedSince` is when the earlier copy was
  // updated, if the text or the JSON file has changed since; "" if not, or with no earlier copy.
  predicate R34(status: string, links: seq<string>, listed: seq<string>, readOn: seq<string>, updatedAt: string, changedSince: string)
  {
    InForce(status) ==>
      |listed| == |readOn| && (forall k :: 0 <= k < |links| ==> links[k] in listed) &&
      forall k :: 0 <= k < |listed| && listed[k] in links ==> ReadInTime(readOn[k], updatedAt, changedSince)
  }

  // `sameId` are the repo's files that have the spec's id, as paths from the spec's folder.
  predicate R35(file: string, sameId: seq<string>)
  {
    forall k :: 0 <= k < |sameId| ==> sameId[k] == file
  }

  // `named` are the lemmas a rule's line names, and `lemmas` those of the repo's models.
  predicate R36(named: seq<string>, lemmas: seq<string>)
  {
    named != [] && forall k :: 0 <= k < |named| ==> named[k] in lemmas
  }

  // `subjects` are all there are; `judged` have facts, and `leftOut` a reason why the rule is not
  // about them.
  predicate R37(subjects: seq<string>, judged: seq<string>, leftOut: seq<string>)
  {
    (forall k :: 0 <= k < |subjects| ==> (subjects[k] in judged) != (subjects[k] in leftOut)) &&
    forall s :: s in judged + leftOut ==> s in subjects
  }

  // A subject that nobody gathered facts for is found, whatever the others are.
  lemma AMissedSubjectIsFound(subjects: seq<string>, judged: seq<string>, leftOut: seq<string>, missed: string)
    requires missed in subjects && missed !in judged && missed !in leftOut
    ensures !R37(subjects, judged, leftOut)
  {
    var k :| 0 <= k < |subjects| && subjects[k] == missed;
    assert !((subjects[k] in judged) != (subjects[k] in leftOut));
  }

  // ---------------------------------------------------------------- an id reads one way

  // A rule's id is never also a spec's, so `ABC-1-4` is rule 4 of ABC-1 and nothing else.
  lemma ARuleIdIsNoSpecId(spec: string, number: string)
    requires IsSpecId(spec) && IsRuleNumber(number)
    ensures !IsSpecId(spec + "-" + number)
  {
    ANumberMoreIsNoSpecId(spec, number, 0);
  }

  lemma ANumberMoreIsNoSpecId(spec: string, number: string, at: nat)
    requires PartsThenNumber(spec, at) && IsRuleNumber(number)
    ensures !PartsThenNumber(spec + "-" + number, at)
    decreases |spec| - at
  {
    var id := spec + "-" + number;
    assert id[|spec|] == '-';
    var h := Scans.ScanEnd(spec, at, PrefixCode);
    assert h < |spec| && spec[h] == '-';
    Scans.ScanEndIs(id, at, h, PrefixCode);
    AHyphenIsInNoNumber(id, h, |spec|);
    if NumberFollows(spec, h) {
      assert spec[h + 1..][0] == spec[h + 1] == id[h + 1];
      assert F.DigitCode(id[h + 1] as int);
    } else {
      ANumberMoreIsNoSpecId(spec, number, h + 1);
    }
  }

  lemma AHyphenIsInNoNumber(id: string, at: nat, hyphen: nat)
    requires at < hyphen < |id| && id[hyphen] == '-'
    ensures !NumberFollows(id, at)
  {
    assert id[at + 1..][hyphen - at - 1] == '-';
  }

  // And it names one spec and one number.
  lemma ARuleIdReadsOneWay(a: string, m: string, b: string, n: string)
    requires IsRuleNumber(m) && IsRuleNumber(n)
    requires a + "-" + m == b + "-" + n
    ensures a == b && m == n
  {
    var id := a + "-" + m;
    assert id[|a|] == '-' && id[|b|] == '-';
    if |a| < |b| { assert id[|a| + 1..] == m; AHyphenIsInNoNumber(id, |a|, |b|); }
    if |b| < |a| { assert id[|b| + 1..] == n; AHyphenIsInNoNumber(id, |b|, |a|); }
    assert id[..|a|] == a && id[..|b|] == b;
    assert id[|a| + 1..] == m && id[|b| + 1..] == n;
  }

  // ---------------------------------------------------------------- specs under specs

  // A spec's id without its number and the hyphen before it.
  function PrefixOf(id: string): string
  {
    var digits := Scans.RunStart(id, 0, |id|, F.DigitCode);
    if digits == 0 then "" else id[..digits - 1]
  }

  // `id` is somewhere under `above`: its prefix goes on from that one's with a further part.
  predicate Under(id: string, above: string)
  {
    U.StartsWithAt(PrefixOf(id), PrefixOf(above) + "-", 0)
  }

  // Of all the specs there are, none is between the two.
  predicate DirectlyUnder(id: string, above: string, all: seq<string>)
  {
    Under(id, above) && forall k :: 0 <= k < |all| ==> !(Under(id, all[k]) && Under(all[k], above))
  }

  lemma UnderCarries(a: string, b: string, c: string)
    requires Under(a, b) && (Under(b, c) || PrefixOf(b) == PrefixOf(c))
    ensures Under(a, c) && |PrefixOf(b)| < |PrefixOf(a)|
  {
    var pa, pb, pc := PrefixOf(a), PrefixOf(b), PrefixOf(c);
    assert pa[..|pb| + 1] == pb + "-";
    if Under(b, c) {
      assert pb[..|pc| + 1] == pc + "-";
      assert pa[..|pc| + 1] == pa[..|pb| + 1][..|pc| + 1] == pb[..|pc| + 1];
    }
  }

  // No spec is lost: one under `top`, at any depth, is directly under `top` or under another spec
  // that is itself under `top`. So going down from index to index reaches every one.
  lemma EverySpecBelowIsReached(id: string, top: string, all: seq<string>) returns (over: string)
    requires Under(id, top)
    ensures DirectlyUnder(id, over, all)
    ensures over == top || (over in all && Under(over, top))
    decreases |PrefixOf(id)| - |PrefixOf(top)|
  {
    UnderCarries(id, top, top);
    if DirectlyUnder(id, top, all) { return top; }
    var k :| 0 <= k < |all| && Under(id, all[k]) && Under(all[k], top);
    UnderCarries(all[k], top, top);
    UnderCarries(id, all[k], top);
    over := EverySpecBelowIsReached(id, all[k], all);
    if over != all[k] { UnderCarries(over, all[k], top); }
  }

  // ---------------------------------------------------------------- when an outside page was read

  // A real day, `YYYY-MM-DD`: the start of it is an RFC 3339 date and time.
  predicate IsDay(day: string) { |day| == 10 && T.IsDateTime(day + "T00:00:00Z") }

  // The day a date, or a date and time, starts with, as a number that is larger for a later day;
  // 0 for a text too short to hold one.
  function DayNumber(text: string): nat
  {
    if |text| < 10 then 0 else T.Four(text, 0) * 10000 + T.Two(text, 5) * 100 + T.Two(text, 8)
  }

  // Not after the spec's last update, and not before the update of the copy it was changed from.
  predicate ReadInTime(day: string, updatedAt: string, changedSince: string)
  {
    IsDay(day) && DayNumber(changedSince) <= DayNumber(day) <= DayNumber(updatedAt)
  }

  // A page read before the last version was written has to be read again when the spec is changed.
  lemma AnOldReadingDoesNotCoverAChange(page: string, day: string, updatedAt: string, changedSince: string)
    requires DayNumber(day) < DayNumber(changedSince)
    ensures !R34("draft", [page], [page], [day], updatedAt, changedSince)
  {
    assert [page][0] == page && [day][0] == day;
  }

  // A later day has a larger number, whichever part of the date differs.
  lemma ALaterDayIsLarger(a: string, b: string)
    requires |a| >= 10 && |b| >= 10
    ensures DayNumber(a) < DayNumber(b) <==>
            T.Four(a, 0) < T.Four(b, 0) ||
            (T.Four(a, 0) == T.Four(b, 0) && (T.Two(a, 5) < T.Two(b, 5) ||
            (T.Two(a, 5) == T.Two(b, 5) && T.Two(a, 8) < T.Two(b, 8))))
  {
  }

  // ---------------------------------------------------------------- what no excuse reaches

  // Who approves and who retires (R15, R19), that every SPD spec applies (R21), and this list
  // itself (R22): an excuse for one of these would let a spec excuse itself from the rest.
  const NeverExcused: seq<string> := ["SPD-1-15", "SPD-1-19", "SPD-1-21", "SPD-1-22"]

  predicate Excusable(id: string) { id !in NeverExcused }

  // An excuse counts when it gives a reason and its rule can be excused.
  predicate ExcuseCounts(id: string, reason: string) { R16([reason]) && Excusable(id) }

  // Whatever reason is written, these rules still block when they do not hold.
  lemma NoExcuseReachesTheseRules(id: string, reason: string)
    requires id in NeverExcused
    ensures !ExcuseCounts(id, reason) && !R22([id])
    ensures VerdictFor("MUST", false, ExcuseCounts(id, reason)) == "blocks"
    ensures VerdictFor("MUST NOT", false, ExcuseCounts(id, reason)) == "blocks"
  {
    assert [id][0] == id;
  }

  // Any other rule, a site's own included, is excused by a written reason.
  lemma EveryOtherRuleCanBeExcused(id: string, reason: string)
    requires id !in NeverExcused && !U.Blank(reason)
    ensures ExcuseCounts(id, reason) && R22([id])
    ensures VerdictFor("MUST", false, ExcuseCounts(id, reason)) == "excused"
  {
  }

  // ---------------------------------------------------------------- retiring a spec

  // An approved spec that depends on a retired one is held up until it lets go of it.
  lemma ARetiredSpecHoldsUpWhatDependsOnIt(dependencies: seq<string>)
    requires "retired" in dependencies
    ensures !R12("approved", dependencies)
  {
    var k :| 0 <= k < |dependencies| && dependencies[k] == "retired";
    assert dependencies[k] != "approved";
  }

  // No tool retires a spec, and none brings one back.
  lemma OnlyAPersonRetires(sameText: bool, sameJson: bool, sameIds: bool)
    ensures !R19("retired", "tool") && !R19("retired", "")
    ensures !R15("approved", "tool", OnlyVersionsChanged("retired", sameText, sameJson, sameIds))
  {
  }

  // From retired, the only ways on are to stay so, or to be a draft with a new version.
  lemma ARetiredSpecComesBackAsADraft(before: string, status: string, now: string)
    ensures R20("retired", before, status, now)
            <==> status == "retired" || (status == "draft" && before != now)
  {
  }

  // ---------------------------------------------------------------- an approved spec in force

  // Compared with the copy in force, an approved spec never goes back to a draft: it is approved
  // text, or it is retired. So a change is drafted somewhere else until a person approves it.
  lemma AnApprovedSpecIsNeverADraftAgain(status: string)
    requires R6(status)
    ensures R32("approved", status) <==> status != "draft"
  {
  }

  // ---------------------------------------------------------------- no circles

  function AllOf(ids: seq<string>): set<string> { set k | 0 <= k < |ids| :: ids[k] }

  // Cleared in a round: every spec it depends on, of those given, was cleared in an earlier one.
  function Cleared(ids: seq<string>, dependsOn: seq<seq<string>>, rounds: nat): set<string>
  {
    if rounds == 0 then {} else NextRound(ids, dependsOn, Cleared(ids, dependsOn, rounds - 1))
  }

  opaque function NextRound(ids: seq<string>, dependsOn: seq<seq<string>>, done: set<string>): set<string>
  {
    set k | 0 <= k < |ids| && Clears(ids, dependsOn, done, k) :: ids[k]
  }

  predicate Clears(ids: seq<string>, dependsOn: seq<seq<string>>, done: set<string>, k: nat)
  {
    k < |dependsOn| ==> forall d :: d in dependsOn[k] && d in ids ==> d in done
  }

  // Specs that depend on each other, directly or through others: each depends on one of the group.
  ghost predicate Circle(ids: seq<string>, dependsOn: seq<seq<string>>, group: set<string>)
  {
    group != {} && (forall m :: m in group ==> m in ids) &&
    forall k :: 0 <= k < |ids| && ids[k] in group ==> StaysIn(dependsOn, group, k)
  }

  // Opaque: each member leads to another, which the prover would follow round and round.
  opaque ghost predicate StaysIn(dependsOn: seq<seq<string>>, group: set<string>, k: nat)
  {
    k < |dependsOn| && exists d :: d in dependsOn[k] && d in group
  }

  // R30 holds exactly when there is no circle, of any length.
  lemma R30FindsEveryCircle(ids: seq<string>, dependsOn: seq<seq<string>>)
    ensures R30(ids, dependsOn) <==> !exists group :: Circle(ids, dependsOn, group)
  {
    reveal NextRound();
    var every := AllOf(ids);
    var n := |every|;
    var cleared := Cleared(ids, dependsOn, n);
    if group :| Circle(ids, dependsOn, group) {
      ACircleNeverClears(ids, dependsOn, group, n);
      var m :| m in group;
      var k :| 0 <= k < |ids| && ids[k] == m;
      assert ids[k] !in cleared;
    }
    if !R30(ids, dependsOn) {
      ClearedGrows(ids, dependsOn, n);
      assert cleared <= every;
      if |cleared| >= n {
        Sq.SubsetCard(cleared, every);
        Sq.SameSizeSubsetIsEqual(cleared, every);
        assert false;
      }
      var left := every - cleared;
      forall k | 0 <= k < |ids| && ids[k] in left
        ensures StaysIn(dependsOn, left, k)
      {
        reveal StaysIn();
        assert ids[k] !in Cleared(ids, dependsOn, n + 1);
        assert !Clears(ids, dependsOn, cleared, k);
      }
      var k :| 0 <= k < |ids| && ids[k] !in cleared;
      assert ids[k] in left;
      assert Circle(ids, dependsOn, left);
    }
  }

  lemma ACircleNeverClears(ids: seq<string>, dependsOn: seq<seq<string>>, group: set<string>, rounds: nat)
    requires Circle(ids, dependsOn, group)
    ensures Cleared(ids, dependsOn, rounds) !! group
  {
    if rounds > 0 {
      ACircleNeverClears(ids, dependsOn, group, rounds - 1);
      NoneOfACircleClears(ids, dependsOn, group, Cleared(ids, dependsOn, rounds - 1));
    }
  }

  lemma NoneOfACircleClears(ids: seq<string>, dependsOn: seq<seq<string>>, group: set<string>, done: set<string>)
    requires Circle(ids, dependsOn, group) && done !! group
    ensures NextRound(ids, dependsOn, done) !! group
  {
    reveal NextRound();
    forall k | 0 <= k < |ids| && ids[k] in group ensures !Clears(ids, dependsOn, done, k)
    {
      reveal StaysIn();
      var d :| d in dependsOn[k] && d in group;
      assert d in ids && d !in done;
    }
  }

  lemma MoreDoneClearsMore(ids: seq<string>, dependsOn: seq<seq<string>>, less: set<string>, more: set<string>)
    requires less <= more
    ensures NextRound(ids, dependsOn, less) <= NextRound(ids, dependsOn, more)
  {
    reveal NextRound();
    forall k | 0 <= k < |ids| && Clears(ids, dependsOn, less, k) ensures Clears(ids, dependsOn, more, k) {}
  }

  // Each round clears one more spec at least, or the rounds are over.
  lemma ClearedGrows(ids: seq<string>, dependsOn: seq<seq<string>>, rounds: nat)
    ensures Cleared(ids, dependsOn, rounds) <= Cleared(ids, dependsOn, rounds + 1)
    ensures |Cleared(ids, dependsOn, rounds)| >= rounds ||
            Cleared(ids, dependsOn, rounds) == Cleared(ids, dependsOn, rounds + 1)
  {
    if rounds > 0 {
      ClearedGrows(ids, dependsOn, rounds - 1);
      var before, now := Cleared(ids, dependsOn, rounds - 1), Cleared(ids, dependsOn, rounds);
      MoreDoneClearsMore(ids, dependsOn, before, now);
      Sq.SubsetCard(before, now);
      if before != now && |before| == |now| { Sq.SameSizeSubsetIsEqual(before, now); }
    }
  }

  // What goes wrong in a circle of two: neither can be approved first, and a new version of one
  // always leaves the other behind.
  lemma ACircleNeverSettles(was: string, now: string)
    ensures !R12("approved", ["draft"])
    ensures R14(true, was, now) ==> !R13("draft", [was], [now])
  {
    assert ["draft"][0] == "draft";
    assert [was][0] == was && [now][0] == now;
  }

  // ---------------------------------------------------------------- levels and `excuse`

  datatype Verdict = Met | Blocks | Excused | Quiet | StaleExcuse | Free

  predicate Absolute(l: B.Level) { l == B.Requirement || l == B.Prohibition }

  // `met`: the rule holds, whether it asks for a thing or forbids it.
  function VerdictOf(l: B.Level, met: bool, excused: bool): Verdict
  {
    if l == B.Permission then (if excused then StaleExcuse else Free)
    else if met then (if excused then StaleExcuse else Met)
    else if Absolute(l) then (if excused then Excused else Blocks)
    else Quiet
  }

  // What the report shows: an unmet SHOULD only in verbose mode, and a rule that holds never.
  predicate Shown(v: Verdict, verbose: bool)
  {
    v == Blocks || v == Excused || v == StaleExcuse || (v == Quiet && verbose)
  }

  // Only a MUST or MUST NOT that does not hold, with no excuse, blocks.
  lemma OnlyAnUnexcusedMustBlocks(l: B.Level, met: bool, excused: bool)
    ensures VerdictOf(l, met, excused) == Blocks <==> Absolute(l) && !met && !excused
  {
  }

  // An excused MUST is mentioned, does not block, and is not met: RFC 2119 still says it does not
  // conform, whatever the reason.
  lemma AnExcuseIsNotConformance(l: B.Level)
    requires Absolute(l)
    ensures VerdictOf(l, false, true) == Excused && Shown(Excused, false)
    ensures !B.Conforms(l, B.DoesNamed(l, true), true)
  {
  }

  // A SHOULD that does not hold is mentioned only in verbose mode, with or without an excuse.
  lemma AnUnmetShouldIsQuiet(l: B.Level, excused: bool)
    requires l == B.Recommendation || l == B.Discouragement
    ensures VerdictOf(l, false, excused) == Quiet
    ensures !Shown(Quiet, false) && Shown(Quiet, true)
  {
  }

  // An excuse for a rule that holds is always reported, so it can be removed.
  lemma AnUnneededExcuseIsReported(l: B.Level)
    ensures VerdictOf(l, true, true) == StaleExcuse && Shown(StaleExcuse, false)
  {
  }

  // The words a report uses.
  function VerdictText(v: Verdict): string
  {
    match v
    case Met => "met" case Blocks => "blocks" case Excused => "excused"
    case Quiet => "quiet" case StaleExcuse => "stale excuse" case Free => "free"
  }

  lemma VerdictTextsAreDistinct(a: Verdict, b: Verdict)
    requires VerdictText(a) == VerdictText(b)
    ensures a == b
  {
  }

  // A rule's level, as its section of RFC 2119 names it; "" for a text with no key word.
  function LevelName(l: B.Level): string
  {
    match l
    case Requirement => "MUST" case Prohibition => "MUST NOT"
    case Recommendation => "SHOULD" case Discouragement => "SHOULD NOT" case Permission => "MAY"
  }

  function LevelIn(text: string): string
  {
    var ks := B.KeywordsOfText(text);
    if |ks| == 0 then "" else LevelName(B.LevelOf(ks[0]))
  }

  // Any other text is read as a MUST, so a rule whose level cannot be read is never let through.
  function LevelNamed(level: string): B.Level
  {
    if level == "MUST NOT" then B.Prohibition
    else if level == "SHOULD" then B.Recommendation
    else if level == "SHOULD NOT" then B.Discouragement
    else if level == "MAY" then B.Permission
    else B.Requirement
  }

  lemma LevelsReadBack(l: B.Level)
    ensures LevelNamed(LevelName(l)) == l
  {
  }

  function VerdictFor(level: string, met: bool, excused: bool): string
  {
    VerdictText(VerdictOf(LevelNamed(level), met, excused))
  }

  predicate ShownFor(level: string, met: bool, excused: bool, verbose: bool)
  {
    Shown(VerdictOf(LevelNamed(level), met, excused), verbose)
  }

  // From the words a checker holds: what blocks is always shown, and a rule whose text has one key
  // word always has a level.
  lemma WhatBlocksIsShown(level: string, met: bool, excused: bool, verbose: bool)
    ensures VerdictFor(level, met, excused) == "blocks" ==> ShownFor(level, met, excused, verbose)
  {
  }

  lemma AStatedRuleHasALevel(text: string)
    ensures R9(text) ==> LevelIn(text) != ""
  {
  }

  // ---------------------------------------------------------------- reading a spec

  // `depends_on` is `<id>@<version>, <id>@<version>`.
  datatype Front = Front(present: bool, id: string, version: string, updatedAt: string,
                         status: string, approvedBy: string, ids: seq<string>, versions: seq<string>)

  function FrontOf(lines: seq<string>): Front
  {
    var parts := DependencyParts(Fm.Field(lines, "depends_on"));
    Front(Fm.BodyStart(lines) > 0, Fm.Field(lines, "id"), Fm.Field(lines, "version"),
          Fm.Field(lines, "updated_at"), Fm.Field(lines, "status"), Fm.Field(lines, "approved_by"),
          seq(|parts|, k requires 0 <= k < |parts| => BeforeAt(parts[k])),
          seq(|parts|, k requires 0 <= k < |parts| => AfterAt(parts[k])))
  }

  function DependencyParts(text: string): seq<string>
  {
    if !U.Blank(text) then U.SplitCodeFrom(text, 44, 0) else []
  }

  // Every dependency has its version beside it, and a file with no front matter has none.
  lemma FrontPairsUp(lines: seq<string>)
    ensures |FrontOf(lines).ids| == |FrontOf(lines).versions|
    ensures !FrontOf(lines).present ==> FrontOf(lines).ids == []
  {
  }

  function BeforeAt(part: string): string
  {
    var at := U.IndexOfFrom(part, "@", 0);
    U.Trim(if at < 0 then part else part[..at])
  }

  function AfterAt(part: string): string
  {
    var at := U.IndexOfFrom(part, "@", 0);
    if at < 0 then "" else U.Trim(part[at + 1..])
  }

  // A line that is a rule's heading, at any level: `### <id>-<number> <name>`, then ` (retired)` or
  // nothing. One that starts so and goes on otherwise, or has a dot where the hyphen goes, is
  // `BadHeading`, never read as text.
  datatype Heading = NoHeading | BadHeading | RuleHeading(number: string, name: string, retired: bool)

  const RetiredMark: string := " (retired)"

  predicate HashCode(c: int) { c == 35 }

  function HeadingOf(line: string, id: string): Heading
  {
    var marks := Scans.ScanEnd(line, 0, HashCode);
    var from := marks + 1 + |id|;
    if !(1 <= marks <= 6) || !U.StartsWithAt(line, " " + id, marks) || from >= |line| then NoHeading
    else if line[from] == '-' then NumberAndName(line[from + 1..])
    else if line[from] == '.' then BadHeading
    else NoHeading
  }

  function NumberAndName(rest: string): Heading
  {
    if U.EndsWith(rest, RetiredMark) then NumberThenName(rest[..|rest| - |RetiredMark|], true)
    else NumberThenName(rest, false)
  }

  function NumberThenName(text: string, retired: bool): Heading
  {
    var end := Scans.ScanEnd(text, 0, F.DigitCode);
    if IsRuleNumber(text[..end]) && (end < |text| ==> text[end] == ' ')
    then RuleHeading(text[..end], U.Trim(text[end..]), retired)
    else BadHeading
  }

  // A rule's heading is found at every level, and what follows its spec's id is its number and name.
  lemma AHeadingIsFound(marks: string, id: string, rest: string)
    requires 1 <= |marks| <= 6 && forall k :: 0 <= k < |marks| ==> marks[k] == '#'
    ensures HeadingOf(marks + (" " + id) + "-" + rest, id) == NumberAndName(rest)
  {
    var line := marks + (" " + id) + "-" + rest;
    var from := |marks| + 1 + |id|;
    assert line[|marks|] == ' ';
    Scans.ScanEndIs(line, 0, |marks|, HashCode);
    assert line[|marks|..|marks| + |" " + id|] == " " + id;
    assert line[from] == '-' && line[from + 1..] == rest;
  }

  // The number and the name read back, retired or not.
  lemma ANumberAndNameReadBack(number: string, name: string, retired: bool)
    requires IsRuleNumber(number)
    requires |name| > 0 && !F.JsSpace(name[0]) && !F.JsSpace(name[|name| - 1])
    requires !U.EndsWith(" " + name, RetiredMark)
    ensures NumberAndName(number + " " + name + (if retired then RetiredMark else ""))
            == RuleHeading(number, name, retired)
  {
    var text := number + " " + name;
    var rest := text + (if retired then RetiredMark else "");
    ANumberThenNameReadsBack(number, name, retired);
    if retired {
      assert rest[|text|..] == RetiredMark && rest[..|rest| - |RetiredMark|] == text;
    } else {
      assert rest == text;
      if U.EndsWith(text, RetiredMark) { ANumberIsNoMark(number, name); }
    }
  }

  lemma ANumberThenNameReadsBack(number: string, name: string, retired: bool)
    requires IsRuleNumber(number)
    requires |name| > 0 && !F.JsSpace(name[0]) && !F.JsSpace(name[|name| - 1])
    ensures NumberThenName(number + " " + name, retired) == RuleHeading(number, name, retired)
  {
    var text := number + " " + name;
    forall k | 0 <= k < |number| ensures F.DigitCode(text[k] as int)
    {
      assert text[k] == number[k];
      if k == 0 { assert 49 <= number[0] as int <= 57; }
    }
    assert text[|number|] == ' ';
    Scans.ScanEndIs(text, 0, |number|, F.DigitCode);
    assert text[..|number|] == number;
    var spaced := " " + name;
    assert text[|number|..] == spaced;
    assert spaced[1] == name[0] && spaced[|name|] == name[|name| - 1];
    Scan2.TrimOf(spaced, 1, 1 + |name|);
    assert spaced[1..1 + |name|] == name;
  }

  // The mark is in the name or nowhere: it cannot begin inside the number.
  lemma ANumberIsNoMark(number: string, name: string)
    requires IsRuleNumber(number) && U.EndsWith(number + " " + name, RetiredMark)
    ensures U.EndsWith(" " + name, RetiredMark)
  {
    var text := number + " " + name;
    var at := |text| - |RetiredMark|;
    assert text[at..] == RetiredMark;
    assert text[at] == ' ' by { assert text[at..][0] == RetiredMark[0]; }
    forall i | 0 <= i < |number| ensures text[i] != ' '
    {
      assert text[i] == number[i];
      assert F.DigitCode(number[i] as int);
    }
    assert at >= |number|;
    assert (" " + name)[at - |number|..] == text[at..];
  }

  // The old form, with a dot, is refused and not read as text.
  lemma ADotIsRefused(id: string, rest: string)
    ensures HeadingOf("### " + id + "." + rest, id) == BadHeading
  {
    var line := "### " + id + "." + rest;
    assert line[0] == '#' && line[1] == '#' && line[2] == '#' && line[3] == ' ';
    Scans.ScanEndIs(line, 0, 3, HashCode);
    assert line[3..3 + |" " + id|] == " " + id;
    assert line[4 + |id|] == '.';
  }

  // The lines that say something about a rule: `- **<label>:** <value>`. A bold label that is none
  // of these is `BadPart`, so a misspelt one is never passed over.
  const Labels: seq<string> :=
    ["Applies to", "Reason", "Proof", "Proof, by lemma", "Proof, not built yet", "Review", "Broken case"]

  datatype Part = NoPart | BadPart | RulePart(title: string, value: string)

  function PartOf(line: string): Part
  {
    var end := if U.StartsWithAt(line, "- **", 0) then U.IndexOfFrom(line, ":**", 4) else -1;
    if end < 0 then NoPart
    else if line[4..end] in Labels then RulePart(line[4..end], U.Trim(line[end + 3..]))
    else BadPart
  }

  lemma APartReadsBack(title: string, value: string)
    requires title in Labels
    ensures PartOf("- **" + title + ":** " + value) == RulePart(title, U.Trim(" " + value))
  {
    var line := "- **" + title + ":** " + value;
    assert line[0..4] == "- **";
    var end := 4 + |title|;
    assert line[end..end + 3] == ":**";
    assert line[4..end] == title && line[end + 3..] == " " + value;
    forall k | 0 <= k < |title| ensures title[k] != ':' {}
    forall k | 4 <= k < end ensures !U.StartsWithAt(line, ":**", k)
    {
      assert line[k] == title[k - 4];
      assert line[k..k + 3][0] == line[k] && ":**"[0] == ':';
    }
    Segments.IndexOfFromIsFirst(line, ":**", 4, end);
  }

  // ---------------------------------------------------------------- against an earlier copy

  // R14's `changed`: the text under the front matter, the JSON file, or what the spec depends on.
  predicate Changed(sameText: bool, sameJson: bool, sameDependencies: bool)
  {
    !(sameText && sameJson && sameDependencies)
  }

  // R15's `onlyVersionsChanged`: at most the versions of the specs it depends on, so an earlier
  // copy that was no more than a draft is never approved by a tool.
  predicate OnlyVersionsChanged(beforeStatus: string, sameText: bool, sameJson: bool, sameIds: bool)
  {
    beforeStatus == "approved" && sameText && sameJson && sameIds
  }

  // A tool's approval of a spec whose dependencies moved still needs a new version.
  lemma AToolsApprovalNeedsANewVersion(was: string, now: string)
    ensures OnlyVersionsChanged("approved", true, true, true)
    ensures R14(Changed(true, true, false), was, now) <==> was != now
  {
  }

  lemma AToolNeverApprovesADraftOrANewText(before: string, sameText: bool, sameJson: bool, sameIds: bool)
    ensures R15("approved", "tool", OnlyVersionsChanged(before, sameText, sameJson, sameIds))
            <==> before == "approved" && sameText && sameJson && sameIds
  {
  }

  // ---------------------------------------------------------------- the same rule twice

  // Two rules with the same words and numbers, whatever their case and punctuation. It cannot see
  // two rules that mean the same in different words.
  predicate SameRule(a: string, b: string) { Texts.HyphenSlug(a) == Texts.HyphenSlug(b) }

  // Copies are the same rule, and being the same carries across a group.
  lemma SameRuleGroups(a: string, b: string, c: string)
    ensures SameRule(a, a)
    ensures SameRule(a, b) && SameRule(b, c) ==> SameRule(a, c)
  {
  }

  // ---------------------------------------------------------------- code with a spec

  // A line that names a rule: its id, not the start of a longer number, nor the end of a longer id.
  predicate CitesRule(line: string, id: string)
  {
    exists k :: 0 <= k < |line| && U.StartsWithAt(line, id, k) &&
                (k > 0 ==> !IdCode(line[k - 1] as int)) &&
                (k + |id| < |line| ==> !F.DigitCode(line[k + |id|] as int))
  }

  // What an id is made of: a prefix's letters and digits, and the hyphen.
  predicate IdCode(c: int) { PrefixCode(c) || c == 45 }

  lemma ALongerPrefixIsAnotherRule()
    ensures CitesRule("ABC-WEB-1-1", "ABC-WEB-1-1") && !CitesRule("ABC-WEB-1-1", "WEB-1-1")
  {
    var line, id := "ABC-WEB-1-1", "WEB-1-1";
    assert U.StartsWithAt(line, line, 0);
    forall k | 0 <= k < |line| && U.StartsWithAt(line, id, k)
      ensures k > 0 && IdCode(line[k - 1] as int)
    {
      assert k + |id| <= |line|;
      assert line[k..k + |id|][0] == line[k] && id[0] == 'W';
      assert k == 4;
    }
  }

  lemma ALongerNumberIsAnotherRule()
    ensures CitesRule("SPD-1-1", "SPD-1-1") && !CitesRule("SPD-1-12", "SPD-1-1")
  {
    assert U.StartsWithAt("SPD-1-1", "SPD-1-1", 0);
    var line, id := "SPD-1-12", "SPD-1-1";
    assert |line| == 8 && |id| == 7;
    forall k | 0 <= k < |line| && U.StartsWithAt(line, id, k)
      ensures k + |id| < |line| && F.DigitCode(line[k + |id|] as int)
    {
      assert line[k..k + |id|][0] == line[k] && id[0] == 'S';
      assert k == 0;
    }
  }

  // ---------------------------------------------------------------- the proof of each rule

  lemma R2Steps()
    ensures R2("SPD-1", "SPD-1.md") && R2("ABC-WEB-1", "ABC-WEB-1.md")
    ensures R2("ABC-WEB-UI-1", "ABC-WEB-UI-1.md") && !R2("ABC-1-2", "ABC-1-2.md")
  {
    Scans.ScanEndIs("SPD-1", 0, 3, PrefixCode);
    assert "SPD-1"[4..] == "1";
    var two := "ABC-WEB-1";
    Scans.ScanEndIs(two, 0, 3, PrefixCode);
    Scans.ScanEndIs(two, 4, 7, PrefixCode);
    assert two[8..] == "1";
    var rule := "ABC-1-2";
    Scans.ScanEndIs(rule, 0, 3, PrefixCode);
    AHyphenIsInNoNumber(rule, 3, 5);
    var three := "ABC-WEB-UI-1";
    Scans.ScanEndIs(three, 0, 3, PrefixCode);
    Scans.ScanEndIs(three, 4, 7, PrefixCode);
    Scans.ScanEndIs(three, 8, 10, PrefixCode);
    assert three[11..] == "1";
    assert PartsThenNumber(three, 8) && PartsThenNumber(three, 4);
  }

  lemma R5Steps()
    ensures R5("1985-04-12T23:20:50.52Z") && !R5("1985-04-12 23:20:50Z")
  {
    T.Example1("1985-04-12T23:20:50.52Z");
    T.TheReaderRefuses("19x5-04-12T23:20:50Z", "1985-04-12 23:20:50Z", "1985-04-12T23:20:50.Z",
                       "1985-04-12T23:20:50+0800", "2023-02-29T00:00:00Z");
  }

  lemma R3Steps()
    ensures R3("2026.12.1")
  {
    assert !F.JsSpace("2026.12.1"[0]);
  }

  lemma R7Steps()
    ensures !R7([1, 2, 1]) && !R7([0])
  {
    assert [1, 2, 1][0] == [1, 2, 1][2];
    assert [0][0] == 0;
  }

  lemma R8Steps()
    ensures !R8([1, 2], [1], [1, 2], []) && !R8([1, 2], [], [1], [])
  {
    assert [1][0] == 1;
    assert [1, 2][1] == 2;
  }

  lemma R11Steps()
    ensures !R11(["examples", "bugs", "excuses"], ["SPD-1-99"], ["SPD-1-3", "SPD-1-4"])
  {
    assert ["SPD-1-99"][0] == "SPD-1-99";
  }

  lemma R12Steps()
    ensures !R12("approved", ["approved", "draft"]) && !R12("approved", ["retired"])
  {
    assert ["approved", "draft"][1] == "draft";
    assert ["retired"][0] == "retired";
  }

  lemma R21Steps()
    ensures !R21(["SPD-1", "SPD-2"], ["SPD-1"])
  {
    assert ["SPD-1", "SPD-2"][1] == "SPD-2";
  }

  lemma R22Steps()
    ensures !R22(["SPD-1-15"]) && !R22(["SPD-1-19"]) && !R22(["SPD-1-21"]) && !R22(["SPD-1-22"])
  {
    assert ["SPD-1-15"][0] == NeverExcused[0] && ["SPD-1-19"][0] == NeverExcused[1];
    assert ["SPD-1-21"][0] == NeverExcused[2] && ["SPD-1-22"][0] == NeverExcused[3];
  }

  lemma R16Steps()
    ensures R16(["The vendor's file has no version."]) && !R16([" "])
  {
    assert !F.JsSpace("The vendor's file has no version."[0]);
    assert [" "][0] == " ";
  }

  lemma R9Steps()
    ensures R9("It MUST run.") && !R9("It runs.")
  {
    var s := "It MUST run.";
    assert B.RunEnd(s, 0) == 2 && B.RunEnd(s, 3) == 7 && B.RunEnd(s, 8) == 11;
    assert s[0..2] == "It" && s[3..7] == "MUST" && s[8..11] == "run";
    assert B.WordsFrom(s, 12) == [] && B.WordsFrom(s, 11) == [];
    assert B.WordsFrom(s, 8) == ["run"] && B.WordsFrom(s, 7) == ["run"];
    assert B.WordsFrom(s, 3) == ["MUST", "run"] && B.WordsFrom(s, 2) == ["MUST", "run"];
    assert B.WordsFrom(s, 0) == ["It", "MUST", "run"];
    assert ["It", "MUST", "run"][1..] == ["MUST", "run"] && ["MUST", "run"][1..] == ["run"];
    assert B.KeywordsIn(["run"]) == [];
    assert B.KeywordsIn(["MUST", "run"]) == [B.Must];
    var t := "It runs.";
    assert B.RunEnd(t, 0) == 2 && B.RunEnd(t, 3) == 7;
    assert t[0..2] == "It" && t[3..7] == "runs";
    assert B.WordsFrom(t, 8) == [] && B.WordsFrom(t, 7) == [];
    assert B.WordsFrom(t, 3) == ["runs"] && B.WordsFrom(t, 2) == ["runs"];
    assert B.WordsFrom(t, 0) == ["It", "runs"];
    assert ["It", "runs"][1..] == ["runs"];
    assert B.KeywordsIn(["runs"]) == [];
  }

  lemma R23Steps()
    ensures R23("A spec has a version") && !R23("")
  {
    assert !F.JsSpace("A spec has a version"[0]);
  }

  lemma R24Steps()
    ensures R24("A refund is a record of its own.") && !R24("")
  {
    assert !F.JsSpace("A refund is a record of its own."[0]);
  }

  lemma R25Steps()
    ensures R25("Every order, paid or not.") && !R25("")
  {
    assert !F.JsSpace("Every order, paid or not."[0]);
  }

  lemma R27Steps()
    ensures R27("approved", "Every total.", "") && R27("draft", "", "Every total.")
    ensures R27("retired", "", "")
    ensures !R27("approved", "", "Every total.") && !R27("draft", "", "")
  {
    assert !F.JsSpace("Every total."[0]);
  }

  lemma R28Steps()
    ensures R28("Every total.", "", "Nothing.") && R28("", "", "Read the wording.")
    ensures !R28("Every total.", "", "") && !R28("", "Every total.", "")
  {
    assert !F.JsSpace("Every total."[0]) && !F.JsSpace("Nothing."[0]);
  }

  lemma R29Steps()
    ensures R29(["ABC-2"], ["ABC-2", "ABC-3"])
    ensures !R29(["ABC-2", "ABC-4"], ["ABC-2", "ABC-3"]) && !R29(["ABC-2"], [])
  {
    assert ["ABC-2", "ABC-3"][0] == "ABC-2";
    assert ["ABC-2", "ABC-4"][1] == "ABC-4";
    assert "ABC-4"[4] == '4' && "ABC-2"[4] == '2' && "ABC-3"[4] == '3';
    assert ["ABC-2"][0] == "ABC-2";
  }

  lemma R30Steps()
    ensures R30(["ABC-1", "ABC-2", "ABC-3"], [["ABC-2", "ABC-3"], ["ABC-3"], []])
    ensures R30(["ABC-1"], [["SPD-1"]])
    ensures !R30(["ABC-1", "ABC-2"], [["ABC-2"], ["ABC-1"]])
    ensures !R30(["ABC-1", "ABC-2", "ABC-3"], [["ABC-2"], ["ABC-3"], ["ABC-1"]])
    ensures !R30(["ABC-1"], [["ABC-1"]])
  {
    AChainIsNoCircle();
    ASpecNotGivenIsNotFollowed();
    ACircleOfTwo();
    ACircleOfThree();
    ACircleOfOne();
  }

  lemma ACircleOfTwo()
    ensures !R30(["ABC-1", "ABC-2"], [["ABC-2"], ["ABC-1"]])
  {
    var on := [["ABC-2"], ["ABC-1"]];
    reveal StaysIn();
    assert on[0][0] == "ABC-2" && on[1][0] == "ABC-1";
    ThisIsACircle(["ABC-1", "ABC-2"], on, {"ABC-1", "ABC-2"});
  }

  lemma ACircleOfThree()
    ensures !R30(["ABC-1", "ABC-2", "ABC-3"], [["ABC-2"], ["ABC-3"], ["ABC-1"]])
  {
    var on := [["ABC-2"], ["ABC-3"], ["ABC-1"]];
    reveal StaysIn();
    assert on[0][0] == "ABC-2" && on[1][0] == "ABC-3" && on[2][0] == "ABC-1";
    ThisIsACircle(["ABC-1", "ABC-2", "ABC-3"], on, {"ABC-1", "ABC-2", "ABC-3"});
  }

  lemma ACircleOfOne()
    ensures !R30(["ABC-1"], [["ABC-1"]])
  {
    var on := [["ABC-1"]];
    reveal StaysIn();
    assert on[0][0] == "ABC-1";
    ThisIsACircle(["ABC-1"], on, {"ABC-1"});
  }

  lemma ThisIsACircle(ids: seq<string>, dependsOn: seq<seq<string>>, group: set<string>)
    requires Circle(ids, dependsOn, group)
    ensures !R30(ids, dependsOn)
  {
    R30FindsEveryCircle(ids, dependsOn);
  }

  // A list where each spec depends only on later ones has no circle.
  lemma AChainIsNoCircle()
    ensures R30(["ABC-1", "ABC-2", "ABC-3"], [["ABC-2", "ABC-3"], ["ABC-3"], []])
  {
    var ids, on := ["ABC-1", "ABC-2", "ABC-3"], [["ABC-2", "ABC-3"], ["ABC-3"], []];
    forall group: set<string> ensures !Circle(ids, on, group) {
      reveal StaysIn();
      // The last leads nowhere, so it is in no circle; then nor is the one before it; then the first.
      assert on[2] == [] && !StaysIn(on, group, 2);
      assert on[1] == [ids[2]] && (StaysIn(on, group, 1) ==> ids[2] in group);
      assert on[0] == [ids[1], ids[2]] && (StaysIn(on, group, 0) ==> ids[1] in group || ids[2] in group);
      assert forall m :: m in ids ==> m == ids[0] || m == ids[1] || m == ids[2];
    }
    R30FindsEveryCircle(ids, on);
  }

  lemma ASpecNotGivenIsNotFollowed()
    ensures R30(["ABC-1"], [["SPD-1"]])
  {
    var ids, on := ["ABC-1"], [["SPD-1"]];
    forall group: set<string> ensures !Circle(ids, on, group) {
      reveal StaysIn();
      // The one spec given leads only to a spec that is not given, which no circle holds.
      assert on[0] == ["SPD-1"] && (StaysIn(on, group, 0) ==> "SPD-1" in group);
      assert "SPD-1"[0] != "ABC-1"[0] && "SPD-1" !in ids;
      assert forall m :: m in ids ==> m == ids[0];
    }
    R30FindsEveryCircle(ids, on);
  }

  lemma R31Steps()
    ensures R31("fixed", false) && R31("excused", true) && R31("issue #12", false)
    ensures !R31("excused", false) && !R31("later", false) && !R31("issue ", false)
  {
    assert "issue #12"[..6] == IssueWord && "issue #12"[6..] == "#12";
    assert !F.JsSpace("#12"[0]);
    assert "later"[0] != IssueWord[0];
    assert "excused"[0] != IssueWord[0];
    assert "issue "[6..] == "";
  }

  lemma R33Steps()
    ensures !R33(["ABC-1 draft"], ["ABC-1 approved"]) && !R33([], ["ABC-1 draft"])
  {
    assert ["ABC-1 draft"][0][6] != ["ABC-1 approved"][0][6];
  }

  lemma R34Steps()
    ensures R34("draft", ["https://calver.org"], ["https://calver.org"], ["2026-12-24"], "2026-12-24T20:15:00Z", "2026-12-24T18:34:30Z")
    ensures R34("approved", ["https://calver.org"], ["https://calver.org"], ["2026-11-03"], "2026-12-24T20:15:00Z", "")
    ensures !R34("draft", ["https://calver.org"], [], [], "2026-12-24T20:15:00Z", "")
    ensures !R34("draft", ["https://calver.org"], ["https://calver.org"], ["2026-11-03"], "2026-12-24T20:15:00Z", "2026-12-01T09:00:00Z")
    ensures !R34("draft", ["https://calver.org"], ["https://calver.org"], ["2026-12-25"], "2026-12-24T20:15:00Z", "")
    ensures !R34("draft", ["https://calver.org"], ["https://calver.org"], ["2026-02-30"], "2026-12-24T20:15:00Z", "")
    ensures !R34("draft", ["https://calver.org"], ["https://calver.org"], [""], "2026-12-24T20:15:00Z", "")
  {
    var page := "https://calver.org";
    assert [page][0] == page;
    ADayIsRead("2026-12-24", "2026-11-03", "2026-02-30");
    assert ["2026-11-03"][0] == "2026-11-03" && ["2026-12-25"][0] == "2026-12-25";
    assert ["2026-02-30"][0] == "2026-02-30" && [""][0] == "";
  }

  lemma R35Steps()
    ensures !R35("ABC-1.md", ["ABC-1.md", "../drafts/ABC-1-new.md"]) && !R35("ABC-1.md", ["../drafts/ABC-1.md"])
  {
    assert ["ABC-1.md", "../drafts/ABC-1-new.md"][1][0] != "ABC-1.md"[0];
    assert ["../drafts/ABC-1.md"][0][0] != "ABC-1.md"[0];
  }

  lemma R36Steps()
    ensures !R36(["Orders.AHeldOrderIsNeverLate"], ["Orders.APaidOrderShips"]) && !R36([], ["Orders.APaidOrderShips"])
  {
    assert ["Orders.AHeldOrderIsNeverLate"][0][8] != ["Orders.APaidOrderShips"][0][8] || ["Orders.AHeldOrderIsNeverLate"][0][9] != ["Orders.APaidOrderShips"][0][9];
  }

  lemma R37Steps()
    ensures R37(["shop", "help", "lint"], ["shop", "help"], ["lint"])
    ensures !R37(["shop", "help"], ["shop"], [])
    ensures !R37(["shop"], ["shop"], ["shop"])
    ensures !R37([], ["shop"], [])
  {
    var all := ["shop", "help", "lint"];
    assert all[0][0] != all[2][0] && all[1][0] != all[2][0] && all[0][0] != all[1][0];
    assert all[0] in all && all[1] in all && all[2] in all;
    assert ["shop", "help"][1] == "help";
    assert ["shop"][0] == "shop";
    assert "shop" in ["shop"] + [];
  }

  lemma ADayIsRead(a: string, b: string, c: string)
    requires a == "2026-12-24" && b == "2026-11-03" && c == "2026-02-30"
    ensures IsDay(a) && IsDay(b) && !IsDay(c)
  {
    reveal T.Parse();
  }

  // Retiring any set of rules keeps every number, so it conforms to R8; and a rule kept with its
  // examples conforms as well.
  lemma R17EveryChoice()
    ensures forall numbers: seq<int>, retired: seq<int> :: R8(numbers, [], numbers, retired)
    ensures R17(true, 0, 0) && R17(false, 1, 1)
  {
  }
}
