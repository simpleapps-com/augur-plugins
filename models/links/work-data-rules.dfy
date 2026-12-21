// Links plugins/simpleapps-work-pane/scripts/work-rules.ts (its proved .dfy) to the model,
// models/WorkData.dfy: every exported rule decides exactly what the model says. The code's records
// are mapped to the model's (`As...`); the code reads by index where the model reads slices.
include "../../plugins/simpleapps-work-pane/scripts/work-rules.dfy"
include "../WorkData.dfy"
include "../WorkLog.dfy"

// augur-formal, from the sources the models include (wiki Proofs).
import Fnd = AugurFormal.Foundation
import FormalUtils = AugurFormal.Utils
import FormalScanInstances = AugurFormal.UtilsScanInstances

// ---------------------------------------------------------------- numbers in text
// The code reads digits by code unit and builds the value; the model is augur-formal's
// `Foundation.Decimal`. These steps say each digit the code adds is the next digit of the text.

lemma DigitIsCode(d: nat)
  requires d < 10
  ensures Fnd.Digit(d) as int == 48 + d
{
  if d == 0 { assert Fnd.Digit(0) == '0'; }
  else if d == 1 { assert Fnd.Digit(1) == '1'; }
  else if d == 2 { assert Fnd.Digit(2) == '2'; }
  else if d == 3 { assert Fnd.Digit(3) == '3'; }
  else if d == 4 { assert Fnd.Digit(4) == '4'; }
  else if d == 5 { assert Fnd.Digit(5) == '5'; }
  else if d == 6 { assert Fnd.Digit(6) == '6'; }
  else if d == 7 { assert Fnd.Digit(7) == '7'; }
  else if d == 8 { assert Fnd.Digit(8) == '8'; }
  else { assert Fnd.Digit(9) == '9'; }
}

// One more digit on a positive number is one more digit on its text.
lemma DecimalStep(a: nat, d: nat)
  requires a >= 1 && d < 10
  ensures Fnd.Decimal(a * 10 + d) == Fnd.Decimal(a) + [Fnd.Digit(d)]
{
  var n := a * 10 + d;
  assert n >= 10 && n / 10 == a && n % 10 == d;
}

// A positive number's text does not start with 0.
lemma DecimalLeads(n: nat)
  requires n >= 1
  ensures Fnd.Decimal(n)[0] != '0'
  decreases n
{
  Fnd.DecimalDigits(n);
  if n < 10 {
    DigitIsCode(n);
  } else {
    DecimalLeads(n / 10);
    Fnd.DecimalDigits(n / 10);
    assert Fnd.Decimal(n)[0] == Fnd.Decimal(n / 10)[0];
  }
}

// From i on, digits to the end give the number the whole text is; any other code unit gives -1.
lemma DecimalFromReads(s: string, i: nat, acc: nat)
  requires 1 <= i <= |s| && acc >= 1 && Fnd.Decimal(acc) == s[..i]
  ensures (forall k :: i <= k < |s| ==> isDigitUnit(s[k] as int)) ==>
    decimalFrom(s, i, acc) >= 1 && Fnd.Decimal(decimalFrom(s, i, acc)) == s
  ensures !(forall k :: i <= k < |s| ==> isDigitUnit(s[k] as int)) ==> decimalFrom(s, i, acc) == -1
  decreases |s| - i
{
  if i == |s| {
    assert s[..i] == s;
  } else if isDigitUnit(s[i] as int) {
    var d: nat := s[i] as int - 48;
    DecimalStep(acc, d);
    DigitIsCode(d);
    assert Fnd.Digit(d) == s[i];
    assert s[..i + 1] == s[..i] + [s[i]];
    DecimalFromReads(s, i + 1, acc * 10 + d);
  }
}

lemma DecimalValueMatchesModel(s: string)
  ensures decimalValue(s) >= 0 ==> WorkData.ReadsAs(s, decimalValue(s))
  ensures decimalValue(s) < 0 ==> decimalValue(s) == -1 && forall n: nat :: !WorkData.ReadsAs(s, n)
  ensures (0 < |s| <= 15 && (|s| == 1 || s[0] != '0') && forall k :: 0 <= k < |s| ==> isDigitUnit(s[k] as int))
    ==> decimalValue(s) >= 0
{
  // Every decimal text is non-empty digits, and only "0" starts with 0.
  forall n: nat ensures |Fnd.Decimal(n)| > 0 && forall k :: 0 <= k < |Fnd.Decimal(n)| ==> '0' <= Fnd.Decimal(n)[k] <= '9' {
    Fnd.DecimalDigits(n);
  }
  forall n: nat | |Fnd.Decimal(n)| > 1 ensures Fnd.Decimal(n)[0] != '0' {
    if n >= 1 { DecimalLeads(n); }
  }
  if |s| == 0 || |s| > 15 || (|s| > 1 && s[0] as int == 48) {
  } else if !isDigitUnit(s[0] as int) {
    assert !('0' <= s[0] <= '9');
  } else {
    var d: nat := s[0] as int - 48;
    DigitIsCode(d);
    assert Fnd.Digit(d) == s[0];
    if d == 0 {
      // A leading 0 passed only as the whole text: "0", which is 0.
      assert |s| == 1 && s == [s[0]];
      assert decimalFrom_fun_spec(s, 1, 0) == 0;
      assert decimalFrom_fun_spec(s, 0, 0) == decimalFrom_fun_spec(s, 1, 0);
      assert decimalValue(s) == 0;
      assert Fnd.Decimal(0) == [Fnd.Digit(0)];
    } else {
      assert Fnd.Decimal(d) == [Fnd.Digit(d)] == s[..1];
      DecimalFromReads(s, 1, d);
      if !(forall k :: 1 <= k < |s| ==> isDigitUnit(s[k] as int)) {
        var k :| 1 <= k < |s| && !isDigitUnit(s[k] as int);
        assert !('0' <= s[k] <= '9');
      }
    }
  }
}

lemma TodoNumberOfMatchesModel(id: string)
  ensures todoNumberOf(id) >= 1 ==> WorkData.TodoNumberIs(id, todoNumberOf(id))
  ensures todoNumberOf(id) < 1 ==> todoNumberOf(id) == -1 && forall n: nat :: !WorkData.TodoNumberIs(id, n)
{
  if |id| >= 8 && id[0..8] == "bc-todo-" {
    var rest := id[8..];
    DecimalValueMatchesModel(rest);
    if decimalValue(rest) == 0 {
      forall n: nat | WorkData.ReadsAs(rest, n) ensures n == 0 { Fnd.DecimalInjective(n, 0); }
    }
  }
}

lemma PositiveValueMatchesModel(s: string)
  ensures positiveValue(s) >= 1 ==> WorkData.PositiveIs(s, positiveValue(s))
  ensures positiveValue(s) < 1 ==> positiveValue(s) == -1 && forall n: nat :: !WorkData.PositiveIs(s, n)
{
  DecimalValueMatchesModel(s);
  if decimalValue(s) == 0 {
    forall n: nat | WorkData.ReadsAs(s, n) ensures n == 0 { Fnd.DecimalInjective(n, 0); }
  }
}

lemma IsMinutesTextMatchesModel(s: string)
  ensures isMinutesText(s) == WorkData.IsMinutes(s)
{
}

lemma MinutesSettingMatchesModel(text: string)
  ensures WorkData.MinutesSettingIs(text, minutesSetting(text))
{
  IsMinutesTextMatchesModel(text);
  DecimalValueMatchesModel(text);
}

// ---------------------------------------------------------------- the code's records, as the model's

function AsParts(p: GithubParts): WorkData.GithubParts { WorkData.GithubParts(p.ok, p.owner, p.repo, p.digits) }

function AsHit(h: Hit): WorkData.Hit
{
  WorkData.Hit(h.ok, if h.end < 0 then 0 else h.end, h.owner, h.repo, h.num, h.project, h.isMessage)
}

function AsRef(r: Ref): WorkData.Ref { WorkData.Ref(r.id, r.closes, r.project) }

function AsRefs(rs: seq<Ref>): seq<WorkData.Ref>
{
  seq(|rs|, k requires 0 <= k < |rs| => AsRef(rs[k]))
}

function AsCtx(c: RefContext): WorkData.RefContext { WorkData.RefContext(c.hasRepo, c.owner, c.repo, c.org) }

function AsHead(h: Head): WorkData.Head
{
  WorkData.Head(h.ok, if h.end < 0 then 0 else h.end, h.author, h.at)
}

function AsSegments(ss: seq<Segment>): seq<WorkData.Segment>
{
  seq(|ss|, k requires 0 <= k < |ss| => WorkData.Segment(ss[k].author, ss[k].at, ss[k].text))
}

lemma AsRefsSplice(rs: seq<Ref>, k: nat, r: Ref)
  requires k < |rs|
  ensures AsRefs(rs[..k] + [r] + rs[k + 1..]) == AsRefs(rs)[..k] + [AsRef(r)] + AsRefs(rs)[k + 1..]
{
}

lemma AsRefsAppend(rs: seq<Ref>, r: Ref)
  ensures AsRefs(rs + [r]) == AsRefs(rs) + [AsRef(r)]
{
}

lemma AsSegmentsCons(s: Segment, ss: seq<Segment>)
  ensures AsSegments([s] + ss) == [WorkData.Segment(s.author, s.at, s.text)] + AsSegments(ss)
{
}

// ---------------------------------------------------------------- the three shared scans
// The only scan inductions in this file: the code's runEnd, runStart and listEnd are
// augur-formal's Scans.ScanEnd, RunStart and ListEnd for every test. Each named scan below then
// links in two calls: this, and the Ext lemma, which meets the code's test with the model's.

lemma RunEndMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures forall ok: int -> bool :: runEnd(s, i, ok) == AugurFormal.Scans.ScanEnd(s, i, ok)
{
  forall ok: int -> bool ensures runEnd(s, i, ok) == AugurFormal.Scans.ScanEnd(s, i, ok) { RunEndIsScanEnd(s, i, ok); }
}

lemma RunEndIsScanEnd(s: string, i: nat, ok: int -> bool)
  requires i <= |s|
  ensures runEnd(s, i, ok) == AugurFormal.Scans.ScanEnd(s, i, ok)
  decreases |s| - i
{
  if i < |s| { RunEndIsScanEnd(s, i + 1, ok); }
}

lemma RunStartMatchesModel(s: string, lo: nat, e: nat)
  requires lo <= e <= |s|
  ensures forall ok: int -> bool :: runStart(s, lo, e, ok) == AugurFormal.Scans.RunStart(s, lo, e, ok)
  decreases e - lo
{
  if lo < e { RunStartMatchesModel(s, lo, e - 1); }
}

lemma ListEndMatchesModel<T>(xs: seq<T>, i: nat)
  requires i <= |xs|
  ensures forall ok: T -> bool :: listEnd(xs, i, ok) == AugurFormal.Scans.ListEnd(xs, i, ok)
  decreases |xs| - i
{
  if i < |xs| { ListEndMatchesModel(xs, i + 1); }
}

// ---------------------------------------------------------------- characters and runs

lemma RepoRunEndMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures repoRunEnd(s, i) == WorkData.RepoRunEnd(s, i)
{
  RunEndMatchesModel(s, i);
  AugurFormal.Scans.ScanEndExt(s, i);
}

// The code's runs are augur-formal's: digits DigitRunEnd, whitespace SpaceRunEnd, and
// non-whitespace WordEnd.
lemma SpaceUnitIsJsSpace()
  ensures forall c :: isSpaceUnit(c) == Fnd.JsSpaceCode(c)
{
}

lemma DigitRunEndMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures digitRunEnd(s, i) == WorkData.U.DigitRunEnd(s, i)
{
  RunEndMatchesModel(s, i);
  AugurFormal.Scans.ScanEndIs(s, i, WorkData.U.DigitRunEnd(s, i), isDigitUnit);
}

lemma SpaceRunEndMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures spaceRunEnd(s, i) == WorkData.U.SpaceRunEnd(s, i)
{
  SpaceUnitIsJsSpace();
  RunEndMatchesModel(s, i);
  FormalFacts.SpaceRunEndSpaces(s, i);
  AugurFormal.Scans.ScanEndIs(s, i, WorkData.U.SpaceRunEnd(s, i), isSpaceUnit);
}

lemma SolidRunEndMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures solidRunEnd(s, i) == WorkData.U.WordEnd(s, i)
{
  SpaceUnitIsJsSpace();
  RunEndMatchesModel(s, i);
  FormalFacts.WordEndStops(s, i);
  AugurFormal.Scans.ScanEndIs(s, i, WorkData.U.WordEnd(s, i), isSolidUnit);
}

lemma AllDigitsFromMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures allDigitsFrom(s, i) == WorkData.D.AllDigits(s[i..])
{
  RunEndMatchesModel(s, i);
  AugurFormal.Scans.ScanEndExt(s, i);
  AugurFormal.Scans.ScanAllSlice(s, i, Fnd.DigitCode);
}

lemma NoLineEndFromMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures noLineEndFrom(s, i) == WorkData.NoLineEnd(s[i..])
{
  RunEndMatchesModel(s, i);
  AugurFormal.Scans.ScanEndExt(s, i);
  AugurFormal.Scans.ScanAllSlice(s, i, WorkData.SI.NotLineTerminatorCode);
}

lemma LowerFromMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures lowerFrom(s, i) == WorkData.U.LowerAscii(s[i..])
  decreases |s| - i
{
  if i < |s| {
    LowerFromMatchesModel(s, i + 1);
    assert s[i..][1..] == s[i + 1..];
    assert s[i..i + 1] == [s[i]];
    var c := s[i] as int;
    if 65 <= c <= 90 { assert StringFromCharCode(c + 32) == [WorkData.U.LowerChar(s[i])]; }
  }
}

lemma LowerMatchesModel(s: string)
  ensures lower(s) == WorkData.U.LowerAscii(s)
{
  LowerFromMatchesModel(s, 0);
  assert s[0..] == s;
}

// ---------------------------------------------------------------- item ids

lemma GithubIdMatchesModel(owner: string, repo: string, num: string, org: string)
  ensures githubId(owner, repo, num, org) == WorkData.GithubId(owner, repo, num, org)
{
  LowerMatchesModel(owner);
  LowerMatchesModel(org);
  LowerMatchesModel(repo);
  LowerMatchesModel(owner + "." + repo);
}

lemma BasecampIdMatchesModel(isMessage: bool, num: string)
  ensures basecampId(isMessage, num) == WorkData.BasecampId(isMessage, num)
{
}

lemma NumberedIdMatchesModel(owner: string, repo: string, num: string, org: string)
  ensures numberedId(owner, repo, num, org) == WorkData.NumberedId(owner, repo, num, org)
{
  GithubIdMatchesModel(owner, repo, num, org);
}

lemma LastHyphenMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures lastHyphenBefore(s, i) == WorkData.U.LastIndexOfCode(s, 45, i)
{
  RunStartMatchesModel(s, 0, i);
  FormalFacts.LastIndexOfCodeFacts(s, 45, i);
  var r := WorkData.U.LastIndexOfCode(s, 45, i);
  AugurFormal.Scans.RunStartIs(s, 0, r + 1, i, (c: int) => (c != 45));
}

lemma FirstDotMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures firstDotFrom(s, i) == WorkData.U.IndexOfCode(s, 46, i)
{
  RunEndMatchesModel(s, i);
  WorkData.U.IndexOfCodeIsFirst(s, 46, i);
  var r := WorkData.U.IndexOfCode(s, 46, i);
  AugurFormal.Scans.ScanEndIs(s, i, if r < 0 then |s| else r, (c: int) => (c != 46));
}

lemma ParseGithubIdMatchesModel(id: string, org: string)
  ensures AsParts(parseGithubId(id, org)) == WorkData.ParseGithubId(id, org)
{
  if !hasAt(id, 0, "gh-") { return; }
  LastHyphenMatchesModel(id, |id|);
  var k := lastHyphenBefore(id, |id|);
  if k <= 3 { return; }
  var digits := id[k + 1..|id|];
  var name := id[3..k];
  assert id[k + 1..] == digits;
  AllDigitsFromMatchesModel(digits, 0);
  assert digits[0..] == digits;
  NoLineEndFromMatchesModel(name, 0);
  assert name[0..] == name;
  FirstDotMatchesModel(name, 0);
}

lemma TodoLabelMatchesModel(id: string)
  ensures todoLabel(id) == WorkData.TodoLabel(id)
{
}

// ---------------------------------------------------------------- "closes"

lemma SpaceStartMatchesModel(s: string, lo: nat, e: nat)
  requires lo <= e <= |s|
  ensures spaceStartBack(s, lo, e) == WorkData.SpaceStart(s, lo, e)
{
  RunStartMatchesModel(s, lo, e);
  AugurFormal.Scans.RunStartExt(s, lo, e);
}

lemma KeywordEndsAtMatchesModel(s: string, lo: nat, e: nat, k: string)
  requires lo <= e <= |s|
  ensures keywordEndsAt(s, lo, e, k) == WorkData.KeywordEndsAt(s, lo, e, k)
{
  if |k| <= e - lo { LowerMatchesModel(s[e - |k|..e]); }
}

// The model's "some keyword ends at e" is the code's nine-way disjunction.
predicate AnyKeyword(s: string, lo: nat, e: nat)
  requires lo <= e <= |s|
{
  WorkData.KeywordEndsAt(s, lo, e, "close") || WorkData.KeywordEndsAt(s, lo, e, "closes") ||
  WorkData.KeywordEndsAt(s, lo, e, "closed") || WorkData.KeywordEndsAt(s, lo, e, "fix") ||
  WorkData.KeywordEndsAt(s, lo, e, "fixes") || WorkData.KeywordEndsAt(s, lo, e, "fixed") ||
  WorkData.KeywordEndsAt(s, lo, e, "resolve") || WorkData.KeywordEndsAt(s, lo, e, "resolves") ||
  WorkData.KeywordEndsAt(s, lo, e, "resolved")
}

lemma KeywordsUnfold(s: string, lo: nat, e: nat)
  requires lo <= e <= |s|
  ensures (exists i :: 0 <= i < |WorkData.Keywords| && WorkData.KeywordEndsAt(s, lo, e, WorkData.Keywords[i])) <==> AnyKeyword(s, lo, e)
{
  var ks := WorkData.Keywords;
  assert ks[0] == "close" && ks[1] == "closes" && ks[2] == "closed";
  assert ks[3] == "fix" && ks[4] == "fixes" && ks[5] == "fixed";
  assert ks[6] == "resolve" && ks[7] == "resolves" && ks[8] == "resolved" && |ks| == 9;
  if exists i :: 0 <= i < |ks| && WorkData.KeywordEndsAt(s, lo, e, ks[i]) {
    var i :| 0 <= i < |ks| && WorkData.KeywordEndsAt(s, lo, e, ks[i]);
    assert i == 0 || i == 1 || i == 2 || i == 3 || i == 4 || i == 5 || i == 6 || i == 7 || i == 8;
  }
  if AnyKeyword(s, lo, e) {
    if WorkData.KeywordEndsAt(s, lo, e, "close") { assert WorkData.KeywordEndsAt(s, lo, e, ks[0]); }
    else if WorkData.KeywordEndsAt(s, lo, e, "closes") { assert WorkData.KeywordEndsAt(s, lo, e, ks[1]); }
    else if WorkData.KeywordEndsAt(s, lo, e, "closed") { assert WorkData.KeywordEndsAt(s, lo, e, ks[2]); }
    else if WorkData.KeywordEndsAt(s, lo, e, "fix") { assert WorkData.KeywordEndsAt(s, lo, e, ks[3]); }
    else if WorkData.KeywordEndsAt(s, lo, e, "fixes") { assert WorkData.KeywordEndsAt(s, lo, e, ks[4]); }
    else if WorkData.KeywordEndsAt(s, lo, e, "fixed") { assert WorkData.KeywordEndsAt(s, lo, e, ks[5]); }
    else if WorkData.KeywordEndsAt(s, lo, e, "resolve") { assert WorkData.KeywordEndsAt(s, lo, e, ks[6]); }
    else if WorkData.KeywordEndsAt(s, lo, e, "resolves") { assert WorkData.KeywordEndsAt(s, lo, e, ks[7]); }
    else { assert WorkData.KeywordEndsAt(s, lo, e, ks[8]); }
  }
}

// closesBefore unfolded: the code alone, proved apart so the model's scan facts are not in its
// context (with them, this one step ran near the time limit and timed out in a full run).
lemma ClosesBeforeIsAny(s: string, start: nat, lo: nat, e1: nat, e: nat)
  requires start <= |s| && lo == (if start >= 24 then start - 24 else 0)
  requires e1 == spaceStartBack(s, lo, start)
  requires e == if e1 > lo && s[e1 - 1] == ':' then spaceStartBack(s, lo, e1 - 1) else e1
  ensures closesBefore(s, start) == anyKeywordEndsAt(s, lo, e)
{
}

lemma {:vcs_split_on_every_assert} ClosesBeforeMatchesModel(s: string, start: nat)
  requires start <= |s|
  ensures closesBefore(s, start) == WorkData.ClosesBefore(s, start)
{
  var lo := if start >= 24 then start - 24 else 0;
  SpaceStartMatchesModel(s, lo, start);
  var e1 := spaceStartBack(s, lo, start);
  if e1 > lo { SpaceStartMatchesModel(s, lo, e1 - 1); }
  var e := if e1 > lo && s[e1 - 1] == ':' then spaceStartBack(s, lo, e1 - 1) else e1;
  var m1 := WorkData.SpaceStart(s, lo, start);
  var m := if m1 > lo && s[m1 - 1] == ':' then WorkData.SpaceStart(s, lo, m1 - 1) else m1;
  assert m1 == e1 && m == e;
  assert WorkData.ClosesBefore(s, start) <==>
    exists i :: 0 <= i < |WorkData.Keywords| && WorkData.KeywordEndsAt(s, lo, e, WorkData.Keywords[i]);
  KeywordEndsAtMatchesModel(s, lo, e, "close");
  KeywordEndsAtMatchesModel(s, lo, e, "closes");
  KeywordEndsAtMatchesModel(s, lo, e, "closed");
  KeywordEndsAtMatchesModel(s, lo, e, "fix");
  KeywordEndsAtMatchesModel(s, lo, e, "fixes");
  KeywordEndsAtMatchesModel(s, lo, e, "fixed");
  KeywordEndsAtMatchesModel(s, lo, e, "resolve");
  KeywordEndsAtMatchesModel(s, lo, e, "resolves");
  KeywordEndsAtMatchesModel(s, lo, e, "resolved");
  KeywordsUnfold(s, lo, e);
  var code :=
    keywordEndsAt(s, lo, e, "close") || keywordEndsAt(s, lo, e, "closes") ||
    keywordEndsAt(s, lo, e, "closed") || keywordEndsAt(s, lo, e, "fix") ||
    keywordEndsAt(s, lo, e, "fixes") || keywordEndsAt(s, lo, e, "fixed") ||
    keywordEndsAt(s, lo, e, "resolve") || keywordEndsAt(s, lo, e, "resolves") ||
    keywordEndsAt(s, lo, e, "resolved");
  ClosesBeforeIsAny(s, start, lo, e1, e);
  assert anyKeywordEndsAt(s, lo, e) == code;
  assert code == AnyKeyword(s, lo, e);
}

// ---------------------------------------------------------------- the five reference forms

lemma AfterSchemeMatchesModel(s: string, i: nat)
  ensures afterScheme(s, i) == WorkData.AfterScheme(s, i)
{
}

lemma GithubUrlAtMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures AsHit(githubUrlAt(s, i)) == WorkData.GithubUrlAt(s, i)
{
  var j := afterScheme(s, i);
  if j >= 0 && hasAt(s, j, "github.com/") {
    var a := j + 11;
    RepoRunEndMatchesModel(s, a);
    var o := repoRunEnd(s, a);
    if o != a && hasAt(s, o, "/") {
      RepoRunEndMatchesModel(s, o + 1);
      var r := repoRunEnd(s, o + 1);
      if r != o + 1 && hasAt(s, r, "/") {
        var k := afterIssuePath(s, r + 1);
        if k >= 0 { DigitRunEndMatchesModel(s, k); }
      }
    }
  }
}

// The code's `hasAt` is augur-formal's StartsWithAt for a word of one character or more: past the
// end, StartsWithAt clamps the position and still fails.
lemma HasAtIsStartsWithAt(s: string, i: nat, w: string)
  requires |w| > 0
  ensures hasAt(s, i, w) == FormalUtils.StartsWithAt(s, w, i)
{
}

// The record path after `/projects/<id>/`: `todos/` or `messages/`, as the model writes it inline.
lemma AfterRecordPathMatchesModel(s: string, i: nat)
  ensures afterRecordPath(s, i) ==
    (if FormalUtils.StartsWithAt(s, "todos/", i) then i + 6
     else if FormalUtils.StartsWithAt(s, "messages/", i) then i + 9 else -1)
{
  HasAtIsStartsWithAt(s, i, "todos/");
  HasAtIsStartsWithAt(s, i, "messages/");
}

lemma BasecampUrlAtMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures AsHit(basecampUrlAt(s, i)) == WorkData.BasecampUrlAt(s, i)
{
  var j := afterScheme(s, i);
  if j >= 0 {
    var b := if hasAt(s, j, "3.") then j + 2 else j;
    HasAtIsStartsWithAt(s, j, "3.");
    HasAtIsStartsWithAt(s, b, "basecamp.com/");
    if hasAt(s, b, "basecamp.com/") {
      var a := b + 13;
      DigitRunEndMatchesModel(s, a);
      var d1 := digitRunEnd(s, a);
      HasAtIsStartsWithAt(s, d1, "/projects/");
      if d1 != a && hasAt(s, d1, "/projects/") {
        var p := d1 + 10;
        DigitRunEndMatchesModel(s, p);
        var d2 := digitRunEnd(s, p);
        HasAtIsStartsWithAt(s, d2, "/");
        if d2 != p && hasAt(s, d2, "/") { BasecampRecordMatchesModel(s, p, d2); }
      }
    }
  }
}

// The tail of a Basecamp link, from `/projects/<id>/` on: the record kind and its id.
lemma BasecampRecordMatchesModel(s: string, p: nat, d2: nat)
  requires p < d2 < |s|
  ensures var n := afterRecordPath(s, d2 + 1);
    n >= 0 ==> digitRunEnd(s, n) == FormalUtils.DigitRunEnd(s, n)
  ensures afterRecordPath(s, d2 + 1) ==
    (if FormalUtils.StartsWithAt(s, "todos/", d2 + 1) then d2 + 7
     else if FormalUtils.StartsWithAt(s, "messages/", d2 + 1) then d2 + 10 else -1)
{
  AfterRecordPathMatchesModel(s, d2 + 1);
  var n := afterRecordPath(s, d2 + 1);
  if n >= 0 { DigitRunEndMatchesModel(s, n); }
}

lemma IssueRefAtMatchesModel(s: string, q: nat)
  requires q <= |s|
  ensures AsHit(issueRefAt(s, q)) == WorkData.IssueRefAt(s, q)
{
  RepoRunEndMatchesModel(s, q);
  var r1 := repoRunEnd(s, q);
  if r1 != q && hasAt(s, r1, "/") { RepoRunEndMatchesModel(s, r1 + 1); }
  var hasOwner := hasAt(s, r1, "/");
  var re := if hasOwner then repoRunEnd(s, r1 + 1) else r1;
  if re + 1 <= |s| { DigitRunEndMatchesModel(s, re + 1); }
}

lemma BareRefAtMatchesModel(s: string, q: nat)
  requires q <= |s|
  ensures AsHit(bareRefAt(s, q)) == WorkData.BareRefAt(s, q)
{
  if q + 1 <= |s| { DigitRunEndMatchesModel(s, q + 1); }
}

lemma BcRefAtMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures AsHit(bcRefAt(s, i)) == WorkData.BcRefAt(s, i)
{
  if i + 2 <= |s| { DigitRunEndMatchesModel(s, i + 2); }
}

// ---------------------------------------------------------------- references in a text

lemma RefContextMatchesModel(isGithub: bool, ref: string, org: string)
  ensures AsCtx(refContext(isGithub, ref, org)) == WorkData.ContextOf(isGithub, ref, org)
{
  RepoRunEndMatchesModel(ref, 0);
  var o := repoRunEnd(ref, 0);
  if o != 0 && hasAt(ref, o, "/") {
    RepoRunEndMatchesModel(ref, o + 1);
    var r := repoRunEnd(ref, o + 1);
    if r != o + 1 && hasAt(ref, r, "#") { DigitRunEndMatchesModel(ref, r + 1); }
  }
}

lemma RefIndexMatchesModel(refs: seq<Ref>, id: string, i: nat)
  requires i <= |refs|
  ensures refIndex(refs, id, i) == WorkData.RefIndex(AsRefs(refs), id, i)
{
  ListEndMatchesModel(refs, i);
  AugurFormal.Scans.ListEndExt(refs, AsRefs(refs), i);
}

lemma AddRefMatchesModel(refs: seq<Ref>, id: string, closes: bool, project: string)
  ensures AsRefs(addRef(refs, id, closes, project)) == WorkData.AddRef(AsRefs(refs), id, closes, project)
{
  RefIndexMatchesModel(refs, id, 0);
  var k := refIndex(refs, id, 0);
  if k < 0 { AsRefsAppend(refs, Ref(id, closes, project)); }
  else {
    var merged := Ref(refs[k].id, refs[k].closes || closes, if project != "" then project else refs[k].project);
    AsRefsSplice(refs, k, merged);
  }
}

lemma ScanGithubUrlsMatchesModel(s: string, i: nat, ctx: RefContext, refs: seq<Ref>)
  requires i <= |s|
  ensures AsRefs(scanGithubUrls(s, i, ctx, refs)) == WorkData.ScanGithubUrls(s, i, AsCtx(ctx), AsRefs(refs))
  decreases |s| - i
{
  if i < |s| {
    GithubUrlAtMatchesModel(s, i);
    var h := githubUrlAt(s, i);
    if !h.ok { ScanGithubUrlsMatchesModel(s, i + 1, ctx, refs); }
    else {
      GithubIdMatchesModel(h.owner, h.repo, h.num, ctx.org);
      ClosesBeforeMatchesModel(s, i);
      var id := githubId(h.owner, h.repo, h.num, ctx.org);
      AddRefMatchesModel(refs, id, closesBefore(s, i), "");
      ScanGithubUrlsMatchesModel(s, h.end, ctx, addRef(refs, id, closesBefore(s, i), ""));
    }
  }
}

lemma IssueRefIdMatchesModel(h: Hit, ctx: RefContext)
  ensures issueRefId(h, ctx) == WorkData.IssueRefId(AsHit(h), AsCtx(ctx))
{
  LowerMatchesModel(h.repo);
  NumberedIdMatchesModel(ctx.owner, ctx.repo, h.num, ctx.org);
  NumberedIdMatchesModel(if h.owner == "" then ctx.org else h.owner, h.repo, h.num, ctx.org);
}

lemma ScanIssueRefsMatchesModel(s: string, i: nat, ctx: RefContext, refs: seq<Ref>)
  requires i <= |s|
  ensures AsRefs(scanIssueRefs(s, i, ctx, refs)) == WorkData.ScanIssueRefs(s, i, AsCtx(ctx), AsRefs(refs))
  decreases |s| - i
{
  if i < |s| {
    IssueRefAtMatchesModel(s, i);
    var h := issueRefAt(s, i);
    if !h.ok { ScanIssueRefsMatchesModel(s, i + 1, ctx, refs); }
    else {
      IssueRefIdMatchesModel(h, ctx);
      ClosesBeforeMatchesModel(s, i);
      var id := issueRefId(h, ctx);
      if id != "" { AddRefMatchesModel(refs, id, closesBefore(s, i), ""); }
      ScanIssueRefsMatchesModel(s, h.end, ctx, if id == "" then refs else addRef(refs, id, closesBefore(s, i), ""));
    }
  }
}

lemma KnownIssueIdMatchesModel(refs: seq<Ref>, num: string, i: nat)
  ensures knownIssueId(refs, num, i) == WorkData.KnownIssueId(AsRefs(refs), num, i)
  decreases |refs| - i
{
  if i < |refs| { KnownIssueIdMatchesModel(refs, num, i + 1); }
}

lemma BareRefIdMatchesModel(refs: seq<Ref>, num: string, ctx: RefContext)
  ensures bareRefId(refs, num, ctx) == WorkData.BareRefId(AsRefs(refs), num, AsCtx(ctx))
{
  KnownIssueIdMatchesModel(refs, num, 0);
  NumberedIdMatchesModel(ctx.owner, ctx.repo, num, ctx.org);
}

lemma ScanBareRefsMatchesModel(s: string, i: nat, ctx: RefContext, refs: seq<Ref>)
  requires i <= |s|
  ensures AsRefs(scanBareRefs(s, i, ctx, refs)) == WorkData.ScanBareRefs(s, i, AsCtx(ctx), AsRefs(refs))
  decreases |s| - i
{
  if i < |s| {
    BareRefAtMatchesModel(s, i);
    var h := bareRefAt(s, i);
    if !h.ok { ScanBareRefsMatchesModel(s, i + 1, ctx, refs); }
    else {
      BareRefIdMatchesModel(refs, h.num, ctx);
      ClosesBeforeMatchesModel(s, i);
      var id := bareRefId(refs, h.num, ctx);
      if id != "" { AddRefMatchesModel(refs, id, closesBefore(s, i), ""); }
      ScanBareRefsMatchesModel(s, h.end, ctx, if id == "" then refs else addRef(refs, id, closesBefore(s, i), ""));
    }
  }
}

lemma ScanBasecampUrlsMatchesModel(s: string, i: nat, refs: seq<Ref>)
  requires i <= |s|
  ensures AsRefs(scanBasecampUrls(s, i, refs)) == WorkData.ScanBasecampUrls(s, i, AsRefs(refs))
  decreases |s| - i
{
  if i < |s| {
    BasecampUrlAtMatchesModel(s, i);
    var h := basecampUrlAt(s, i);
    if !h.ok { ScanBasecampUrlsMatchesModel(s, i + 1, refs); }
    else {
      ClosesBeforeMatchesModel(s, i);
      var id := basecampId(h.isMessage, h.num);
      AddRefMatchesModel(refs, id, closesBefore(s, i), h.project);
      ScanBasecampUrlsMatchesModel(s, h.end, addRef(refs, id, closesBefore(s, i), h.project));
    }
  }
}

lemma ScanBcRefsMatchesModel(s: string, i: nat, refs: seq<Ref>)
  requires i <= |s|
  ensures AsRefs(scanBcRefs(s, i, refs)) == WorkData.ScanBcRefs(s, i, AsRefs(refs))
  decreases |s| - i
{
  if i < |s| {
    BcRefAtMatchesModel(s, i);
    var h := bcRefAt(s, i);
    if !h.ok { ScanBcRefsMatchesModel(s, i + 1, refs); }
    else {
      ClosesBeforeMatchesModel(s, i);
      var id := basecampId(false, h.num);
      AddRefMatchesModel(refs, id, closesBefore(s, i), "");
      ScanBcRefsMatchesModel(s, h.end, addRef(refs, id, closesBefore(s, i), ""));
    }
  }
}

lemma ExtractRefsMatchesModel(s: string, ctx: RefContext)
  ensures AsRefs(extractRefs(s, ctx)) == WorkData.ExtractRefs(s, AsCtx(ctx))
{
  assert AsRefs([]) == [];
  ScanGithubUrlsMatchesModel(s, 0, ctx, []);
  var a := scanGithubUrls(s, 0, ctx, []);
  ScanIssueRefsMatchesModel(s, 0, ctx, a);
  var b := scanIssueRefs(s, 0, ctx, a);
  ScanBareRefsMatchesModel(s, 0, ctx, b);
  var c := scanBareRefs(s, 0, ctx, b);
  ScanBasecampUrlsMatchesModel(s, 0, c);
  ScanBcRefsMatchesModel(s, 0, scanBasecampUrls(s, 0, c));
}

// ---------------------------------------------------------------- comment headings

lemma LastLineEndMatchesModel(s: string, lo: nat, hi: nat)
  requires lo <= hi <= |s|
  ensures lastLineEndIn(s, lo, hi) == WorkData.LastLineEnd(s, lo, hi)
{
  RunStartMatchesModel(s, lo, hi);
  AugurFormal.Scans.RunStartExt(s, lo, hi);
}

lemma HeadTailEndMatchesModel(s: string, t: nat)
  requires t <= |s|
  ensures headTailEnd(s, t) == WorkData.HeadTailEnd(s, t)
{
  SolidRunEndMatchesModel(s, t);
  var e := solidRunEnd(s, t);
  SpaceRunEndMatchesModel(s, e);
  LastLineEndMatchesModel(s, e, spaceRunEnd(s, e));
}

lemma HeadFromMatchesModel(s: string, a: nat, m: nat)
  requires a < m <= |s|
  ensures AsHead(headFrom(s, a, m)) == WorkData.HeadFrom(s, a, m)
  decreases |s| - m
{
  if m + 3 <= |s| {
    HeadTailEndMatchesModel(s, m + 3);
    SolidRunEndMatchesModel(s, m + 3);
  }
  if m < |s| { HeadFromMatchesModel(s, a, m + 1); }
}

lemma HeadAtMatchesModel(s: string, p: nat)
  requires p <= |s|
  ensures AsHead(headAt(s, p)) == WorkData.HeadAt(s, p)
{
  if p + 5 <= |s| { HeadFromMatchesModel(s, p + 4, p + 5); }
}

lemma NextHeadMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures nextHead(s, i) == WorkData.NextHead(s, i)
  decreases |s| - i
{
  if i < |s| { HeadAtMatchesModel(s, i); NextHeadMatchesModel(s, i + 1); }
}

lemma CommentsFromMatchesModel(s: string, p: nat)
  requires p <= |s|
  requires p == |s| || headAt(s, p).ok
  ensures AsSegments(commentsFrom(s, p)) == WorkData.CommentsFrom(s, p)
  decreases |s| - p
{
  if p < |s| {
    HeadAtMatchesModel(s, p);
    var h := headAt(s, p);
    NextHeadMatchesModel(s, h.end);
    var q := nextHead(s, h.end);
    CommentsFromMatchesModel(s, q);
    AsSegmentsCons(Segment(h.author, h.at, s[h.end..q]), commentsFrom(s, q));
  }
}

lemma SplitSegmentsMatchesModel(body: string, author: string, at: string)
  ensures AsSegments(splitSegments(body, author, at)) == WorkData.SplitSegments(body, author, at)
{
  NextHeadMatchesModel(body, 0);
  var first := nextHead(body, 0);
  CommentsFromMatchesModel(body, first);
  AsSegmentsCons(Segment(author, at, body[0..first]), commentsFrom(body, first));
}

// ---------------------------------------------------------------- frontmatter

function AsValue(v: YamlValue): WorkData.YamlValue { WorkData.YamlValue(v.isList, v.scalar, v.items) }

function AsKind(k: LineKind): WorkData.LineKind
{
  match k
  case blank => WorkData.Blank
  case item => WorkData.Item
  case pair => WorkData.Pair
  case bad => WorkData.Bad
}

function AsLine(l: YamlLine): WorkData.YamlLine { WorkData.YamlLine(AsKind(l.kind), l.key, l.rest) }

function AsEntries(es: seq<YamlEntry>): seq<WorkData.YamlEntry>
{
  seq(|es|, k requires 0 <= k < |es| => WorkData.YamlEntry(es[k].key, AsValue(es[k].value)))
}

function AsProblems(ps: seq<YamlProblem>): seq<WorkData.YamlProblem>
{
  seq(|ps|, k requires 0 <= k < |ps| => WorkData.YamlProblem(if ps[k].line < 0 then 0 else ps[k].line, ps[k].kind, ps[k].text))
}

function AsYaml(y: Yaml): WorkData.Yaml { WorkData.Yaml(AsEntries(y.entries), AsProblems(y.problems)) }

lemma TrimMatchesModel(s: string)
  ensures trimText(s) == WorkData.U.Trim(s)
{
  SpaceRunEndMatchesModel(s, 0);
  var a := WorkData.U.SpaceRunEnd(s, 0);
  SpaceStartMatchesModel(s, a, |s|);
  FormalFacts.SpaceRunEndSpaces(s, 0);
  FormalFacts.TrimIs(s, a, WorkData.SpaceStart(s, a, |s|));
}

lemma HasMarkFromMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures hasMarkFrom(s, i) <==> exists k :: i <= k < |s| && WorkData.Mark(s[k] as int)
{
  RunEndMatchesModel(s, i);
}

lemma HasDoubleQuoteFromMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures hasDoubleQuoteFrom(s, i) <==> exists k :: i <= k < |s| && s[k] == '"'
{
  RunEndMatchesModel(s, i);
}

lemma FormatScalarMatchesModel(text: string)
  ensures formatScalar(text) == WorkData.FormatScalar(text)
{
  HasMarkFromMatchesModel(text, 0);
  HasDoubleQuoteFromMatchesModel(text, 0);
}

lemma FormatItemsMatchesModel(items: seq<string>, i: nat)
  ensures formatItemsFrom(items, i) == WorkData.FormatItems(items, i)
  decreases |items| - i
{
  if i < |items| {
    FormatScalarMatchesModel(items[i]);
    FormatItemsMatchesModel(items, i + 1);
  }
}

lemma FormatListMatchesModel(items: seq<string>)
  ensures formatList(items) == WorkData.FormatList(items)
{
  FormatItemsMatchesModel(items, 0);
}

lemma ParseScalarMatchesModel(raw: string)
  ensures parseScalar(raw) == WorkData.ParseScalar(raw)
{
  TrimMatchesModel(raw);
  var v := trimText(raw);
  if |v| >= 2 {
    NoLineEndFromMatchesModel(v[1..|v| - 1], 0);
    assert v[1..|v| - 1][0..] == v[1..|v| - 1];
  }
}

lemma CommaFromMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures commaFrom(s, i) == WorkData.CommaFrom(s, i)
{
  RunEndMatchesModel(s, i);
  AugurFormal.Scans.ScanEndExt(s, i);
}

lemma SplitItemsMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures splitItemsFrom(s, i) == WorkData.SplitItems(s, i)
  decreases |s| - i
{
  CommaFromMatchesModel(s, i);
  var c := commaFrom(s, i);
  ParseScalarMatchesModel(s[i..c]);
  // splitItemsFrom is its loop's spec: one unfolding of each side lines them up.
  assert splitItemsFrom(s, i) == splitItemsFrom_fun_spec(s, i);
  if c < |s| {
    SplitItemsMatchesModel(s, c + 1);
    assert splitItemsFrom(s, c + 1) == splitItemsFrom_fun_spec(s, c + 1);
  }
}

lemma ParseValueMatchesModel(raw: string)
  ensures AsValue(parseValue(raw)) == WorkData.ParseValue(raw)
{
  TrimMatchesModel(raw);
  var v := trimText(raw);
  ParseScalarMatchesModel(v);
  if |v| >= 2 {
    TrimMatchesModel(v[1..|v| - 1]);
    var inner := trimText(v[1..|v| - 1]);
    SplitItemsMatchesModel(inner, 0);
  }
}

lemma KeyRunEndMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures keyRunEnd(s, i) == WorkData.KeyRunEnd(s, i)
{
  RunEndMatchesModel(s, i);
  AugurFormal.Scans.ScanEndExt(s, i);
}

lemma ItemStartMatchesModel(line: string)
  ensures itemStart(line) == WorkData.ItemStart(line)
{
  SpaceRunEndMatchesModel(line, 0);
  var i := spaceRunEnd(line, 0);
  if i + 1 <= |line| {
    SpaceRunEndMatchesModel(line, i + 1);
    var j := spaceRunEnd(line, i + 1);
    NoLineEndFromMatchesModel(line, j);
  }
}

lemma ClassifyLineMatchesModel(line: string)
  ensures AsLine(classifyLine(line)) == WorkData.ClassifyLine(line)
{
  SpaceRunEndMatchesModel(line, 0);
  var s := spaceRunEnd(line, 0);
  if s + 1 <= |line| { NoLineEndFromMatchesModel(line, s + 1); }
  ItemStartMatchesModel(line);
  KeyRunEndMatchesModel(line, 0);
  var k := keyRunEnd(line, 0);
  if k + 1 <= |line| { NoLineEndFromMatchesModel(line, k + 1); }
}

lemma EntryIndexMatchesModel(es: seq<YamlEntry>, key: string, i: nat)
  requires i <= |es|
  ensures entryIndex(es, key, i) == WorkData.EntryIndex(AsEntries(es), key, i)
{
  ListEndMatchesModel(es, i);
  AugurFormal.Scans.ListEndExt(es, AsEntries(es), i);
}

lemma SetEntryMatchesModel(es: seq<YamlEntry>, key: string, value: YamlValue)
  ensures AsEntries(setEntry(es, key, value)) ==
    WorkData.L.KeepEachKey(AsEntries(es), [WorkData.YamlEntry(key, AsValue(value))], WorkData.EntryKey, 0)
{
  EntryIndexMatchesModel(es, key, 0);
  var k := entryIndex(es, key, 0);
  var e := YamlEntry(key, value);
  var t := WorkData.YamlEntry(key, AsValue(value));
  AugurFormal.Scans.ListEndAgree(AsEntries(es), AsEntries(es), 0,
    (y: WorkData.YamlEntry) => WorkData.EntryKey(y) != WorkData.EntryKey(t),
    (y: WorkData.YamlEntry) => y.key != key);
  var ki := WorkData.L.KeyIndex(AsEntries(es), WorkData.EntryKey, t);
  assert ki == (if k < 0 then |es| else k);
  assert WorkData.L.KeepEachKey(AsEntries(es), [t], WorkData.EntryKey, 0) ==
    (if ki == |es| then AsEntries(es) + [t] else AsEntries(es)[..ki] + [t] + AsEntries(es)[ki + 1..]);
  if k < 0 { assert AsEntries(es + [e]) == AsEntries(es) + [WorkData.YamlEntry(key, AsValue(value))]; }
  else { assert AsEntries(es[..k] + [e] + es[k + 1..]) == AsEntries(es)[..k] + [WorkData.YamlEntry(key, AsValue(value))] + AsEntries(es)[k + 1..]; }
}

lemma PushItemFromMatchesModel(es: seq<YamlEntry>, i: nat, listKey: string, item: string)
  ensures AsEntries(pushItemFrom(es, i, listKey, item)) == WorkData.PushItemFrom(AsEntries(es), i, listKey, item)
  decreases |es| - i
{
  if i < |es| {
    PushItemFromMatchesModel(es, i + 1, listKey, item);
    var e := es[i];
    var head := if e.key == listKey then YamlEntry(e.key, YamlValue(true, "", e.value.items + [item])) else e;
    var rest := pushItemFrom(es, i + 1, listKey, item);
    assert AsEntries([head] + rest) == [WorkData.YamlEntry(head.key, AsValue(head.value))] + AsEntries(rest);
  } else {
    assert AsEntries([]) == [];
  }
}

lemma PushItemMatchesModel(es: seq<YamlEntry>, listKey: string, item: string)
  ensures AsEntries(pushItem(es, listKey, item)) == WorkData.PushItem(AsEntries(es), listKey, item)
{
  PushItemFromMatchesModel(es, 0, listKey, item);
}

lemma ReadPairMatchesModel(yaml: Yaml, i: nat, key: string, rest: string)
  ensures AsYaml(readPair(yaml, i, key, rest)) == WorkData.ReadPair(AsYaml(yaml), i, key, rest)
{
  TrimMatchesModel(rest);
  ParseValueMatchesModel(rest);
  var value := if |trimText(rest)| == 0 then YamlValue(true, "", []) else parseValue(rest);
  SetEntryMatchesModel(yaml.entries, key, value);
  EntryIndexMatchesModel(yaml.entries, key, 0);
  var p := YamlProblem(i, "duplicate", key);
  assert AsProblems(yaml.problems + [p]) == AsProblems(yaml.problems) + [WorkData.YamlProblem(i, "duplicate", key)];
}

lemma ReadLinesMatchesModel(lines: seq<string>, i: nat, listKey: string, yaml: Yaml)
  ensures AsYaml(readLines(lines, i, listKey, yaml)) == WorkData.ReadLines(lines, i, listKey, AsYaml(yaml))
  decreases |lines| - i
{
  if i < |lines| {
    ClassifyLineMatchesModel(lines[i]);
    var line := classifyLine(lines[i]);
    if line.kind == blank { ReadLinesMatchesModel(lines, i + 1, listKey, yaml); }
    else if line.kind == item && listKey != "" {
      ParseScalarMatchesModel(line.rest);
      PushItemMatchesModel(yaml.entries, listKey, parseScalar(line.rest));
      ReadLinesMatchesModel(lines, i + 1, listKey, Yaml(pushItem(yaml.entries, listKey, parseScalar(line.rest)), yaml.problems));
    } else if line.kind == pair {
      TrimMatchesModel(line.rest);
      ReadPairMatchesModel(yaml, i, line.key, line.rest);
      ReadLinesMatchesModel(lines, i + 1, if |trimText(line.rest)| == 0 then line.key else "", readPair(yaml, i, line.key, line.rest));
    } else {
      TrimMatchesModel(lines[i]);
      var bad := YamlProblem(i, "bad", trimText(lines[i]));
      assert AsProblems(yaml.problems + [bad]) == AsProblems(yaml.problems) + [WorkData.YamlProblem(i, "bad", trimText(lines[i]))];
      ReadLinesMatchesModel(lines, i + 1, listKey, Yaml(yaml.entries, yaml.problems + [bad]));
    }
  }
}

lemma ParseYamlMatchesModel(lines: seq<string>)
  ensures AsYaml(parseYaml(lines)) == WorkData.ParseYaml(lines)
{
  assert AsYaml(Yaml([], [])) == WorkData.Yaml([], []);
  ReadLinesMatchesModel(lines, 0, "", Yaml([], []));
}

// ---------------------------------------------------------------- field formats

lemma IdRestFromMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures idRestFrom(s, i) <==> forall k :: i <= k < |s| ==> WorkData.IdChar(s[k] as int)
{
  RunEndMatchesModel(s, i);
  AugurFormal.Scans.ScanReaches(s, i, |s|, isIdRestUnit);
}

lemma IsIdTextMatchesModel(s: string)
  ensures isIdText(s) == WorkData.IsId(s)
{
  if |s| > 0 { IdRestFromMatchesModel(s, 1); }
}

lemma HasSolidFromMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures hasSolidFrom(s, i) <==> exists k :: i <= k < |s| && !Fnd.JsSpaceCode(s[k] as int)
{
  RunEndMatchesModel(s, i);
}

lemma EqualsFromMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures equalsFrom(s, i) == WorkData.EqualsCount(s[i..])
  decreases |s| - i
{
  if i < |s| { EqualsFromMatchesModel(s, i + 1); assert s[i..][1..] == s[i + 1..]; }
}

lemma EqualsAtMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures equalsAt(s, i) == WorkData.FirstEquals(s, i)
{
  RunEndMatchesModel(s, i);
  AugurFormal.Scans.ScanEndExt(s, i);
}

lemma DigitsAtMatchesModel(s: string, i: nat, n: nat)
  requires n > 0 || i <= |s|
  ensures digitsAt(s, i, n) == WorkData.TS.DigitsAt(s, i, n)
  decreases n
{
  if n > 0 {
    if i < |s| {
      DigitsAtMatchesModel(s, i + 1, n - 1);
      assert isDigitUnit(s[i] as int) == ('0' <= s[i] <= '9');
      if WorkData.TS.DigitsAt(s, i, n) {
        assert '0' <= s[i] <= '9';
        assert WorkData.TS.DigitsAt(s, i + 1, n - 1);
      }
    }
  }
}

lemma DayPartMatchesModel(s: string)
  ensures isDayPart(s) == WorkData.DayPart(s)
{
  DigitsAtMatchesModel(s, 0, 4);
  DigitsAtMatchesModel(s, 5, 2);
  DigitsAtMatchesModel(s, 8, 2);
}

lemma AfterSecondsMatchesModel(s: string, p: nat)
  requires p <= |s|
  ensures afterSeconds(s, p) == WorkData.AfterSeconds(s, p)
{
  DigitsAtMatchesModel(s, p + 1, 2);
  if p + 4 <= |s| { DigitRunEndMatchesModel(s, p + 4); }
}

lemma AfterZoneMatchesModel(s: string, p: nat)
  requires p <= |s|
  ensures afterZone(s, p) == WorkData.AfterZone(s, p)
{
  DigitsAtMatchesModel(s, p + 1, 2);
  DigitsAtMatchesModel(s, p + 3, 2);
  DigitsAtMatchesModel(s, p + 4, 2);
}

lemma IsWhenTextMatchesModel(s: string)
  ensures isWhenText(s) == WorkData.IsWhen(s)
{
  DayPartMatchesModel(s);
  DigitsAtMatchesModel(s, 11, 2);
  DigitsAtMatchesModel(s, 14, 2);
  if |s| >= 16 {
    AfterSecondsMatchesModel(s, 16);
    AfterZoneMatchesModel(s, afterSeconds(s, 16));
  }
}

lemma MatchesFormatMatchesModel(format: string, v: string)
  ensures matchesFormat(format, v) == WorkData.MatchesFormat(format, v)
{
  IsIdTextMatchesModel(v);
  HasSolidFromMatchesModel(v, 0);
  EqualsFromMatchesModel(v, 0);
  assert v[0..] == v;
  EqualsAtMatchesModel(v, 0);
  RepoRunEndMatchesModel(v, 0);
  var a := repoRunEnd(v, 0);
  if a + 1 <= |v| { RepoRunEndMatchesModel(v, a + 1); }
  AllDigitsFromMatchesModel(v, 0);
  IsWhenTextMatchesModel(v);
  DayPartMatchesModel(v);
  DigitsAtMatchesModel(v, 11, 2);
  DigitsAtMatchesModel(v, 14, 2);
}

lemma HoldsFromMatchesModel(xs: seq<string>, x: string, i: nat)
  requires i <= |xs|
  ensures holdsFrom(xs, x, i) == (x in xs[i..])
{
  ListEndMatchesModel(xs, i);
  var t := xs[i..];
  if x in t { var k :| 0 <= k < |t| && t[k] == x; assert xs[i + k] == x; }
}

lemma HoldsMatchesModel(xs: seq<string>, x: string)
  ensures holds(xs, x) == (x in xs)
{
  HoldsFromMatchesModel(xs, x, 0);
  assert xs[0..] == xs;
}

lemma RepeatsAtMatchesModel(xs: seq<string>, i: nat)
  requires i < |xs|
  ensures repeatsAt(xs, i) == (xs[i] in xs[..i])
{
  HoldsMatchesModel(xs[0..i], xs[i]);
}

lemma ScalarProblemMatchesModel(isList: bool, v: string, hasEnum: bool, allowed: seq<string>, format: string)
  ensures scalarProblem(isList, v, hasEnum, allowed, format) == WorkData.ScalarProblem(isList, v, hasEnum, allowed, format)
{
  HoldsMatchesModel(allowed, v);
  MatchesFormatMatchesModel(format, v);
}

lemma IdFromFileMatchesModel(name: string, folder: string)
  ensures idFromFile(name, folder) == WorkData.IdFromFile(name, folder)
{
}

// ---------------------------------------------------------------- order

lemma CompareFromMatchesModel(a: string, b: string, i: nat)
  requires i <= |a| && i <= |b|
  ensures compareFrom(a, b, i) == WorkData.U.CompareFrom(a, b, i)
  decreases |a| - i
{
  if i < |a| && i < |b| { CompareFromMatchesModel(a, b, i + 1); }
}

// The code's order is augur-formal's.
lemma CompareTextMatchesModel(a: string, b: string)
  ensures compareText(a, b) == WorkData.U.CompareFrom(a, b, 0)
{
  CompareFromMatchesModel(a, b, 0);
}

lemma LaterTextMatchesModel(a: string, b: string)
  ensures laterText(a, b) == WorkData.LaterText(a, b)
{
  CompareTextMatchesModel(a, b);
}

lemma EarlierPresentMatchesModel(a: string, b: string)
  ensures earlierPresent(a, b) == WorkData.EarlierPresent(a, b)
{
  CompareTextMatchesModel(b, a);
}

// ---------------------------------------------------------------- refresh and briefs

lemma IsLockStaleMatchesModel(now: int, lockedAt: int)
  ensures isLockStale(now, lockedAt) == WorkData.IsLockStale(now, lockedAt)
{
}

// ---------------------------------------------------------------- check log and staleness (GH34)

lemma IsOkLogLineMatchesModel(line: string)
  ensures isOkLogLine(line) == WorkData.IsOkLogLine(line)
{
  SolidRunEndMatchesModel(line, 0);
  var a := solidRunEnd(line, 0);
  if a < |line| { SolidRunEndMatchesModel(line, a + 1); }
}

// ---------------------------------------------------------------- log times (WorkLog)

lemma StampShapeFromMatchesModel(s: string, i: nat)
  requires |s| == 20 && i <= 20
  ensures stampShapeFrom(s, i) <==> forall k :: i <= k < 20 ==>
    if WorkLog.StampTemplate[k] == 'd' then '0' <= s[k] <= '9' else s[k] == WorkLog.StampTemplate[k]
  decreases 20 - i
{
  if i < 20 { StampShapeFromMatchesModel(s, i + 1); }
}

lemma StampShapeMatchesModel(s: string)
  ensures stampShape(s) == WorkLog.IsStampShape(s)
{
  if |s| == 20 { StampShapeFromMatchesModel(s, 0); }
}

lemma TwoAtMatchesModel(s: string, i: nat)
  requires i + 2 <= |s| && '0' <= s[i] <= '9' && '0' <= s[i + 1] <= '9'
  ensures twoAt(s, i) == WorkLog.T.Two(s, i)
{
}

lemma DaysFromCivilMatchesModel(y: int, m: int, d: int)
  requires y >= 1 && 1 <= m <= 12 && d >= 1
  ensures daysFromCivil(y, m, d) == WorkLog.C.DaysFromCivil(y, m, d)
{
}

lemma MaxDayMatchesModel(y: nat, m: nat)
  ensures maxDay(y, m) == WorkLog.SH.DaysIn(m, y)
{
}

lemma StampMsMatchesModel(s: string)
  ensures stampMs(s) == WorkLog.StampMs(s)
{
  StampShapeMatchesModel(s);
  if WorkLog.IsStampShape(s) {
    assert forall k :: k in {0, 1, 2, 3, 5, 6, 8, 9, 11, 12, 14, 15, 17, 18} ==> '0' <= s[k] <= '9' by {
      // Each digit slot of the template, spelled out: the solver does not unfold the literal by index.
      var t := WorkLog.StampTemplate;
      assert t[0] == 'd' && t[1] == 'd' && t[2] == 'd' && t[3] == 'd' && t[5] == 'd' && t[6] == 'd';
      assert t[8] == 'd' && t[9] == 'd' && t[11] == 'd' && t[12] == 'd' && t[14] == 'd';
      assert t[15] == 'd' && t[17] == 'd' && t[18] == 'd';
    }
    TwoAtMatchesModel(s, 0);
    TwoAtMatchesModel(s, 2);
    TwoAtMatchesModel(s, 5);
    TwoAtMatchesModel(s, 8);
    TwoAtMatchesModel(s, 11);
    TwoAtMatchesModel(s, 14);
    TwoAtMatchesModel(s, 17);
    var y := WorkLog.T.Four(s, 0);
    var m := WorkLog.T.Two(s, 5);
    if y >= 1970 && 1 <= m <= 12 {
      MaxDayMatchesModel(y, m);
      if 1 <= WorkLog.T.Two(s, 8) { DaysFromCivilMatchesModel(y, m, WorkLog.T.Two(s, 8)); }
    }
  }
}

lemma LineTimeMatchesModel(line: string)
  ensures lineTime(line) == WorkLog.LineTime(line)
{
  if |line| >= 21 { StampMsMatchesModel(line[..20]); }
}

lemma LastOkFromMatchesModel(lines: seq<string>, n: nat)
  requires n <= |lines|
  ensures lastOkFrom(lines, n) == WorkLog.LastOkMs(lines, n)
{
  if n > 0 {
    LastOkFromMatchesModel(lines, n - 1);
    IsOkLogLineMatchesModel(lines[n - 1]);
    LineTimeMatchesModel(lines[n - 1]);
  }
}

lemma LastOkMsMatchesModel(lines: seq<string>)
  ensures lastOkMs(lines) == WorkLog.LastOkMs(lines, |lines|)
{
  LastOkFromMatchesModel(lines, |lines|);
}

lemma FirstNotBeforeInserts(x: string, s: seq<string>, i: nat)
  requires i <= |s|
  ensures i <= firstNotBefore(x, s, i) <= |s|
  ensures WorkLog.U.InsertText(x, s[i..]) ==
    s[i..firstNotBefore(x, s, i)] + [x] + s[firstNotBefore(x, s, i)..]
  decreases |s| - i
{
  if i < |s| {
    CompareTextMatchesModel(x, s[i]);
    assert s[i..][0] == s[i];
    if compareText(x, s[i]) > 0 {
      FirstNotBeforeInserts(x, s, i + 1);
      assert s[i..][1..] == s[i + 1..];
    }
  }
}

lemma InsertTextMatchesModel(x: string, s: seq<string>)
  ensures insertText(x, s) == WorkLog.U.InsertText(x, s)
{
  FirstNotBeforeInserts(x, s, 0);
  assert s[0..] == s;
}

lemma SortTextsFromMatchesModel(xs: seq<string>, j: nat)
  requires j <= |xs|
  ensures sortTextsFrom(xs, WorkLog.U.SortedTexts(xs[j..]), j) == WorkLog.U.SortedTexts(xs)
{
  if j == 0 {
    assert xs[0..] == xs;
  } else {
    InsertTextMatchesModel(xs[j - 1], WorkLog.U.SortedTexts(xs[j..]));
    assert xs[j - 1..][0] == xs[j - 1] && xs[j - 1..][1..] == xs[j..];
    SortTextsFromMatchesModel(xs, j - 1);
  }
}

lemma SortTextsMatchesModel(xs: seq<string>)
  ensures sortTexts(xs) == WorkLog.U.SortedTexts(xs)
{
  assert xs[|xs|..] == [];
  SortTextsFromMatchesModel(xs, |xs|);
}

lemma NamesToolNotLoadedMatchesModel(text: string)
  ensures namesToolNotLoaded(text) == WorkLog.NamesToolNotLoaded(text)
{
  OccursInMatchesModel(text, "tool not loaded", 0);
}

lemma SyncLogWordMatchesModel(failed: bool, partial: bool)
  ensures syncLogWord(failed, partial) == WorkLog.LogWord(failed, partial)
{
}

lemma DateTimeHeadFromMatchesModel(s: string, i: nat)
  requires |s| >= 19 && i <= 19
  ensures dateTimeHeadFrom(s, i) <==> forall k :: i <= k < 19 ==>
    if WorkLog.DateTimeTemplate[k] == 'd' then '0' <= s[k] <= '9' else s[k] == WorkLog.DateTimeTemplate[k]
  decreases 19 - i
{
  if i < 19 { DateTimeHeadFromMatchesModel(s, i + 1); }
}

lemma DateTimeHeadMatchesModel(s: string)
  ensures dateTimeHead(s) == WorkLog.IsDateTimeHead(s)
{
  if |s| >= 19 { DateTimeHeadFromMatchesModel(s, 0); }
}

lemma DigitsEndMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures digitsEnd(s, i) == WorkLog.T.DigitsEnd(s, i)
  decreases |s| - i
{
  if i < |s| { DigitsEndMatchesModel(s, i + 1); }
}

lemma ZoneAtMatchesModel(s: string)
  requires |s| >= 19
  ensures zoneAt(s) == WorkLog.ZoneAt(s)
{
  if |s| > 19 { DigitsEndMatchesModel(s, 20); }
}

lemma FractionMsMatchesModel(s: string, z: nat)
  requires 19 <= z <= |s| && z != 20
  ensures fractionMs(s, z) == WorkLog.FractionMs(s, z)
{
}

lemma IsZoneMatchesModel(s: string, z: nat)
  ensures isZone(s, z) == WorkLog.IsZone(s, z)
{
  if z + 6 == |s| && z < |s| {
    TwoDigitsReadAsModel(s, z + 1);
    TwoDigitsReadAsModel(s, z + 4);
  }
}

// Two digits read by the code are augur-formal's `Timestamps.Two`, when both are digits.
lemma TwoDigitsReadAsModel(s: string, i: nat)
  requires i + 2 <= |s|
  ensures '0' <= s[i] <= '9' && '0' <= s[i + 1] <= '9' ==> twoAt(s, i) == WorkLog.T.Two(s, i)
{
}

lemma ZoneMinutesMatchesModel(s: string, z: nat)
  requires WorkLog.IsZone(s, z)
  ensures zoneMinutes(s, z) == WorkLog.ZoneMinutes(s, z)
{
  if s[z] != 'Z' {
    TwoDigitsReadAsModel(s, z + 1);
    TwoDigitsReadAsModel(s, z + 4);
  }
}

lemma DateTimeMsMatchesModel(s: string)
  ensures dateTimeMs(s) == WorkLog.DateTimeMs(s)
{
  DateTimeHeadMatchesModel(s);
  if WorkLog.IsDateTimeHead(s) {
    assert forall k :: k in {0, 1, 2, 3, 5, 6, 8, 9, 11, 12, 14, 15, 17, 18} ==> '0' <= s[k] <= '9' by {
      // Each digit slot of the template, spelled out: the solver does not unfold the literal by index.
      var t := WorkLog.DateTimeTemplate;
      assert t[0] == 'd' && t[1] == 'd' && t[2] == 'd' && t[3] == 'd' && t[5] == 'd' && t[6] == 'd';
      assert t[8] == 'd' && t[9] == 'd' && t[11] == 'd' && t[12] == 'd' && t[14] == 'd';
      assert t[15] == 'd' && t[17] == 'd' && t[18] == 'd';
    }
    TwoAtMatchesModel(s, 0);
    TwoAtMatchesModel(s, 2);
    TwoAtMatchesModel(s, 5);
    TwoAtMatchesModel(s, 8);
    TwoAtMatchesModel(s, 11);
    TwoAtMatchesModel(s, 14);
    TwoAtMatchesModel(s, 17);
    var y := WorkLog.T.Four(s, 0);
    var m := WorkLog.T.Two(s, 5);
    if y >= 1970 && 1 <= m <= 12 {
      MaxDayMatchesModel(y, m);
      if 1 <= WorkLog.T.Two(s, 8) { DaysFromCivilMatchesModel(y, m, WorkLog.T.Two(s, 8)); }
    }
    ZoneAtMatchesModel(s);
    var z := WorkLog.ZoneAt(s);
    if z >= 0 {
      IsZoneMatchesModel(s, z);
      if WorkLog.IsZone(s, z) {
        FractionMsMatchesModel(s, z);
        ZoneMinutesMatchesModel(s, z);
      }
    }
  }
}

lemma OneLineFromMatchesModel(s: string, i: nat)
  ensures oneLineFrom(s, i) == WorkData.TF.OneLineFrom(s, i)
  decreases |s| - i
{
  if i < |s| {
    CharactersMatchModel(s[i] as int, s, 0, "");
    OneLineFromMatchesModel(s, i + 1);
  }
}

lemma OneLineMatchesModel(s: string)
  ensures oneLine(s) == WorkData.TF.OneLine(s)
{
  OneLineFromMatchesModel(s, 0);
}

lemma LogOverflowsMatchesModel(lines: int)
  ensures logOverflows(lines) == WorkData.LogOverflows(lines)
{
}

lemma IsWorkStaleMatchesModel(hasCheck: bool, checkMs: int, hasSync: bool, syncMs: int, now: int, minutes: int)
  ensures isWorkStale(hasCheck, checkMs, hasSync, syncMs, now, minutes)
       == WorkData.IsWorkStale(hasCheck, checkMs, hasSync, syncMs, now, minutes)
{
}

lemma AutoSyncOfMatchesModel(value: string)
  ensures autoSyncOf(value) == WorkData.AutoSyncOf(value)
{
}

lemma ProjectOfRefMatchesModel(ref: string)
  ensures projectOfRef(ref) == WorkData.ProjectOfRef(ref)
{
  if |ref| >= 9 { DigitRunEndMatchesModel(ref, 9); }
}

lemma IsAutoHubMatchesModel(summary: string)
  ensures isAutoHub(summary) == WorkData.IsAutoHub(summary)
{
}

lemma IsVisibleNameMatchesModel(name: string)
  ensures isVisibleName(name) == WorkData.IsVisibleName(name)
{
}

lemma AllItemsFromMatchesModel(names: seq<string>, i: nat)
  requires i <= |names|
  ensures allItemsFrom(names, i) <==> forall k :: i <= k < |names| ==> names[k] == "items"
{
  ListEndMatchesModel(names, i);
}

lemma IsEmptyHubMatchesModel(others: seq<string>, visibleItems: int)
  ensures isEmptyHub(others, visibleItems) == WorkData.IsEmptyHub(others, visibleItems)
{
  AllItemsFromMatchesModel(others, 0);
}

lemma ProjectInUrlFromMatchesModel(url: string, i: nat)
  requires i <= |url|
  ensures projectInUrlFrom(url, i) == WorkData.ProjectInUrlFrom(url, i)
  decreases |url| - i
{
  if i < |url| {
    if i + 10 <= |url| { DigitRunEndMatchesModel(url, i + 10); }
    ProjectInUrlFromMatchesModel(url, i + 1);
  }
}

lemma ProjectInUrlMatchesModel(url: string)
  ensures projectInUrl(url) == WorkData.ProjectInUrl(url)
{
  ProjectInUrlFromMatchesModel(url, 0);
}

lemma TableCellFromMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures tableCellFrom(s, i) == WorkData.TF.TableCellFrom(s, i)
  decreases |s| - i
{
  if i < |s| {
    SpaceRunEndMatchesModel(s, i);
    FormalScanInstances.SpaceRunEndIsScanEnd(s, i);
    if Fnd.JsSpaceCode(s[i] as int) { TableCellFromMatchesModel(s, spaceRunEnd(s, i)); }
    else { TableCellFromMatchesModel(s, i + 1); }
  }
}

lemma TableCellMatchesModel(text: string)
  ensures tableCell(text) == WorkData.TF.TableCell(text)
{
  TableCellFromMatchesModel(text, 0);
}

lemma IsQuietMatchesModel(updatedMs: int, todayMs: int)
  ensures isQuiet(updatedMs, todayMs) == WorkData.IsQuiet(updatedMs, todayMs)
{
}

lemma WhenMsMatchesModel(s: string)
  ensures whenMs(s) == WorkLog.WhenMs(s)
{
  DateTimeMsMatchesModel(s);
  DateTimeMsMatchesModel(s + "Z");
  DateTimeMsMatchesModel(s + "T00:00:00Z");
}

lemma MarkersInOrderMatchesModel(start: int, end: int)
  ensures markersInOrder(start, end) == WorkData.MarkersInOrder(start, end)
{
}

// ---------------------------------------------------------------- the digest and the list

lemma IsBotNameMatchesModel(p: string)
  ensures isBotName(p) == WorkData.IsBotName(p)
{
}

lemma LastSetMatchesModel(flags: seq<bool>, i: nat)
  requires i <= |flags|
  ensures lastSetBefore(flags, i) == WorkData.LastSet(flags, i)
  decreases i
{
  if i > 0 { LastSetMatchesModel(flags, i - 1); }
}

lemma LastMineIndexMatchesModel(mine: seq<bool>)
  ensures lastMineIndex(mine) == WorkData.LastMineIndex(mine)
{
  LastSetMatchesModel(mine, |mine|);
}

lemma WaitsOnMatchesModel(hasAuthor: bool, isMe: bool, isBot: bool)
  ensures waitsOn(hasAuthor, isMe, isBot) == WorkData.WaitsOn(hasAuthor, isMe, isBot)
{
}

lemma HoldsUpMatchesModel(owners: int, anyIsMe: bool)
  ensures holdsUp(owners, anyIsMe) == WorkData.HoldsUp(owners, anyIsMe)
{
}

lemma DueMatchesModel(due: string, today: string, dueMs: int, todayMs: int)
  ensures isOverdue(due, today) == WorkData.IsOverdue(due, today)
  ensures isDueSoon(due, today, dueMs, todayMs) == WorkData.IsDueSoon(due, today, dueMs, todayMs)
  ensures isStale(dueMs, todayMs) == WorkData.IsStale(dueMs, todayMs)
{
  CompareTextMatchesModel(due, today);
}

lemma IsUnfetchedMatchesModel(id: string, known: bool)
  ensures isUnfetched(id, known) == WorkData.IsUnfetched(id, known)
{
}

lemma RowsLeftOutMatchesModel(total: int)
  ensures rowsLeftOut(total) == WorkData.RowsLeftOut(total)
{
}

lemma ImpactOrderMatchesModel(ba: int, bb: int, da: int, db: int, sa: string, sb: string)
  ensures impactOrder(ba, bb, da, db, sa, sb) == WorkData.ImpactOrder(ba, bb, da, db, sa, sb)
{
  CompareTextMatchesModel(if sa == "" then "9" else sa, if sb == "" then "9" else sb);
}

lemma NumberTextFromMatchesModel(d: string, i: nat)
  requires i <= |d|
  ensures numberTextFrom(d, i) == WorkData.DT.NumberTextFrom(d, i)
  decreases |d| - i
{
  if i + 1 < |d| { NumberTextFromMatchesModel(d, i + 1); }
}

lemma ShortRefMatchesModel(id: string, org: string)
  ensures shortRef(id, org) == WorkData.ShortRef(id, org)
{
  ParseGithubIdMatchesModel(id, org);
  NumberTextFromMatchesModel(parseGithubId(id, org).digits, 0);
}

lemma IsMineMatchesModel(ownedRepo: bool, anyIsMe: bool)
  ensures isMine(ownedRepo, anyIsMe) == WorkData.IsMine(ownedRepo, anyIsMe)
{
}

lemma IsListedMatchesModel(isBasecamp: bool, isAssigned: bool, isIssue: bool, watched: bool)
  ensures isListed(isBasecamp, isAssigned, isIssue, watched) == WorkData.IsListed(isBasecamp, isAssigned, isIssue, watched)
{
}

lemma IssueOrderMatchesModel(repoA: string, repoB: string, numberA: int, numberB: int)
  ensures issueOrder(repoA, repoB, numberA, numberB) == WorkData.IssueOrder(repoA, repoB, numberA, numberB)
{
  CompareTextMatchesModel(repoA, repoB);
}

lemma SiteOfMatchesModel(sites: seq<string>, hub: string)
  ensures siteOf(sites, hub) == WorkData.SiteOf(sites, hub)
{
}

lemma TodoOrderMatchesModel(siteA: string, siteB: string, updatedA: string, updatedB: string)
  ensures todoOrder(siteA, siteB, updatedA, updatedB) == WorkData.TodoOrder(siteA, siteB, updatedA, updatedB)
{
  CompareTextMatchesModel(siteA, siteB);
  CompareTextMatchesModel(updatedB, updatedA);
}

lemma StartsGroupMatchesModel(first: bool, prevKey: string, key: string)
  ensures startsGroup(first, prevKey, key) == WorkData.StartsGroup(first, prevKey, key)
{
}

// ---------------------------------------------------------------- the chart

function AsEdges(es: seq<Edge>): seq<WorkData.Edge>
{
  seq(|es|, k requires 0 <= k < |es| => WorkData.Edge(es[k].from, es[k].to, es[k].closes))
}

lemma NodeNameMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures nodeNameFrom(s, i) == WorkData.NodeName(s[i..])
  decreases |s| - i
{
  if i < |s| {
    NodeNameMatchesModel(s, i + 1);
    assert s[i..][1..] == s[i + 1..];
    assert s[i..i + 1] == [s[i]];
  }
}

lemma NodeIdMatchesModel(id: string)
  ensures nodeId(id) == WorkData.NodeId(id)
{
  NodeNameMatchesModel(id, 0);
  assert id[0..] == id;
}

lemma LabelFromMatchesModel(s: string, i: nat)
  ensures labelFrom(s, i) == WorkData.LabelFrom(s, i)
  decreases |s| - i
{
  if i < |s| { LabelFromMatchesModel(s, i + 1); }
}

lemma ChartLabelMatchesModel(text: string)
  ensures chartLabel(text) == WorkData.ChartLabel(text)
{
  LabelFromMatchesModel(text, 0);
}

lemma ChartTitleMatchesModel(title: string)
  ensures chartTitle(title) == WorkData.ChartTitle(title)
{
}

lemma ChartRefMatchesModel(id: string)
  ensures chartRef(id) == WorkData.ChartRef(id)
{
  ParseGithubIdMatchesModel(id, "");
  LastHyphenMatchesModel(id, |id|);
}

lemma ArrowOfMatchesModel(closes: bool)
  ensures arrowOf(closes) == WorkData.ArrowOf(closes)
{
}

lemma HtmlFromMatchesModel(s: string, i: nat)
  ensures htmlFrom(s, i) == WorkData.HtmlFrom(s, i)
  decreases |s| - i
{
  if i < |s| { HtmlFromMatchesModel(s, i + 1); }
}

lemma HtmlTextMatchesModel(text: string)
  ensures htmlText(text) == WorkData.HtmlText(text)
{
  HtmlFromMatchesModel(text, 0);
}

lemma EdgeIndexMatchesModel(es: seq<Edge>, from: string, to: string, i: nat)
  requires i <= |es|
  ensures edgeIndex(es, from, to, i) == WorkData.EdgeIndex(AsEdges(es), from, to, i)
{
  ListEndMatchesModel(es, i);
  AugurFormal.Scans.ListEndExt(es, AsEdges(es), i);
}

lemma AddEdgeMatchesModel(es: seq<Edge>, from: string, to: string, closes: bool)
  ensures AsEdges(addEdge(es, from, to, closes)) == WorkData.AddEdge(AsEdges(es), from, to, closes)
{
  EdgeIndexMatchesModel(es, from, to, 0);
  var k := edgeIndex(es, from, to, 0);
  if k < 0 {
    assert AsEdges(es + [Edge(from, to, closes)]) == AsEdges(es) + [WorkData.Edge(from, to, closes)];
  } else {
    var e := Edge(es[k].from, es[k].to, es[k].closes || closes);
    assert AsEdges(es[..k] + [e] + es[k + 1..]) == AsEdges(es)[..k] + [WorkData.Edge(e.from, e.to, e.closes)] + AsEdges(es)[k + 1..];
  }
}

// ---------------------------------------------------------------- follow

lemma IsRootItemMatchesModel(isBasecamp: bool, ownedRepo: bool)
  ensures isRootItem(isBasecamp, ownedRepo) == WorkData.IsRootItem(isBasecamp, ownedRepo)
{
}

lemma FollowKindMatchesModel(id: string, org: string, owned: bool)
  ensures followKind(id, org, owned) == WorkData.FollowKind(id, org, owned)
{
  ParseGithubIdMatchesModel(id, org);
}

lemma TodoProjectMatchesModel(linkProject: string, elsewhere: string, hubProjects: seq<string>)
  ensures todoProject(linkProject, elsewhere, hubProjects) == WorkData.TodoProject(linkProject, elsewhere, hubProjects)
{
}

lemma OccursInMatchesModel(s: string, w: string, i: nat)
  requires i <= |s|
  ensures occursIn(s, w, i) == WorkData.U.IncludesFrom(s, w, i)
  decreases |s| - i
{
  FormalFacts.IncludesFromStep(s, w, i);
  if i < |s| { OccursInMatchesModel(s, w, i + 1); }
}

lemma MovedAwayMatchesModel(htmlUrl: string, org: string, repo: string)
  ensures movedAway(htmlUrl, org, repo) == WorkData.MovedAway(htmlUrl, org, repo)
{
  LowerMatchesModel(htmlUrl);
  LowerMatchesModel("/" + org + "/" + repo + "/issues/");
  OccursInMatchesModel(lower(htmlUrl), lower("/" + org + "/" + repo + "/issues/"), 0);
}

lemma IsPrunedMatchesModel(isGithub: bool, isRoot: bool, visited: bool)
  ensures isPruned(isGithub, isRoot, visited) == WorkData.IsPruned(isGithub, isRoot, visited)
{
}

lemma FollowStepMatchesModel(found: bool, moved: bool, open: bool)
  ensures followStep(found, moved, open) == FollowStep.failed <==> WorkData.FollowStepOf(found, moved, open) == WorkData.FollowFailed
  ensures followStep(found, moved, open) == FollowStep.moved <==> WorkData.FollowStepOf(found, moved, open) == WorkData.FollowMoved
  ensures followStep(found, moved, open) == FollowStep.closed <==> WorkData.FollowStepOf(found, moved, open) == WorkData.FollowClosed
  ensures followStep(found, moved, open) == FollowStep.kept <==> WorkData.FollowStepOf(found, moved, open) == WorkData.FollowKept
{
}

lemma ImportStepMatchesModel(closed: bool, hasPrior: bool, priorIsTarget: bool)
  ensures importStep(closed, hasPrior, priorIsTarget) == ImportStep.skip <==> WorkData.ImportStepOf(closed, hasPrior, priorIsTarget) == WorkData.ImportSkip
  ensures importStep(closed, hasPrior, priorIsTarget) == ImportStep.remove <==> WorkData.ImportStepOf(closed, hasPrior, priorIsTarget) == WorkData.ImportRemove
  ensures importStep(closed, hasPrior, priorIsTarget) == ImportStep.move <==> WorkData.ImportStepOf(closed, hasPrior, priorIsTarget) == WorkData.ImportMove
  ensures importStep(closed, hasPrior, priorIsTarget) == ImportStep.write <==> WorkData.ImportStepOf(closed, hasPrior, priorIsTarget) == WorkData.ImportWrite
{
}

lemma IsHubForMatchesModel(hubId: string, followed: seq<string>, repo: string)
  ensures isHubFor(hubId, followed, repo) == WorkData.IsHubFor(hubId, followed, repo)
{
  HoldsMatchesModel(followed, repo);
}

// ---------------------------------------------------------------- GitHub and Basecamp items

lemma ItemWordsMatchModel(isPull: bool, closed: bool, name: string)
  ensures issueKind(isPull) == WorkData.IssueKind(isPull)
  ensures statusOf(closed) == WorkData.StatusOf(closed)
  ensures orUnknown(name) == WorkData.OrUnknown(name)
{
}

lemma TodoStatusMatchesModel(completed: bool, trashed: bool)
  ensures todoStatus(completed, trashed) == WorkData.TodoStatus(completed, trashed)
{
}

lemma IsClosedItemMatchesModel(id: string, prefix: string, open: bool)
  ensures isClosedItem(id, prefix, open) == WorkData.IsClosedItem(id, prefix, open)
{
  if hasAt(id, 0, prefix) && |id| > |prefix| {
    var rest := id[|prefix|..|id|];
    AllDigitsFromMatchesModel(rest, 0);
    assert rest[0..] == rest && id[|prefix|..] == rest;
  }
}

lemma SlugFromMatchesModel(s: string, i: nat, started: bool, gap: bool)
  ensures slugFrom(s, i, started, gap) == WorkData.TF.HyphenSlugFrom(s, i, started, gap)
  decreases |s| - i
{
  if i < |s| {
    SlugFromMatchesModel(s, i + 1, started, started);
    SlugFromMatchesModel(s, i + 1, true, false);
  }
}

lemma SlugMatchesModel(name: string)
  ensures slug(name) == WorkData.TF.HyphenSlug(name)
{
  LowerMatchesModel(name);
  SlugFromMatchesModel(lower(name), 0, false, false);
}

lemma HubIdForMatchesModel(projectName: string, project: string)
  ensures hubIdFor(projectName, project) == WorkData.HubIdFor(projectName, project)
{
  SlugMatchesModel(projectName);
}

lemma BrEndMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures brEnd(s, i) == WorkData.TF.BrEnd(s, i)
{
  if i + 3 <= |s| {
    LowerMatchesModel(s[i..i + 3]);
    SpaceRunEndMatchesModel(s, i + 3);
    FormalScanInstances.SpaceRunEndIsScanEnd(s, i + 3);
  }
}

lemma PlainFromMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures plainFrom(s, i) == WorkData.TF.BreaksAsNewlinesFrom(s, i)
  decreases |s| - i
{
  if i < |s| {
    BrEndMatchesModel(s, i);
    var e := brEnd(s, i);
    if e > 0 { PlainFromMatchesModel(s, e); } else { PlainFromMatchesModel(s, i + 1); }
  }
}

lemma PlainTextMatchesModel(html: string)
  ensures plainText(html) == WorkData.TF.BreaksAsNewlines(html)
{
  PlainFromMatchesModel(html, 0);
}

// ---------------------------------------------------------------- the exported character rules

lemma CharactersMatchModel(c: int, s: string, i: nat, w: string)
  ensures isWordUnit(c) == Fnd.WordCode(c)
  ensures isSpaceUnit(c) == Fnd.JsSpaceCode(c)
  ensures isLineEndUnit(c) == Fnd.LineTerminatorCode(c)
  // augur-formal's StartsWithAt clamps an index past the end to the end, where it holds for the
  // empty word; hasAt does not. Every word the scripts look for has a code unit.
  ensures hasAt(s, i, w) == (i <= |s| && WorkData.U.StartsWithAt(s, w, i))
{
}

lemma NumberTextMatchesModel(digits: string)
  ensures numberText(digits) == WorkData.DT.NumberText(digits)
{
  NumberTextFromMatchesModel(digits, 0);
}

lemma SettingsMatchModel(value: string, isSet: bool, minutes: int)
  ensures orgOf(value) == WorkData.OrgOf(value)
  ensures syncMinutesOf(isSet, minutes) == WorkData.SyncMinutesOf(isSet, minutes)
{
}

// ---------------------------------------------------------------- feedback counts (GH76)

function AsFeedbackSites(s: seq<FeedbackSite>): seq<WorkData.FeedbackSite>
{
  seq(|s|, k requires 0 <= k < |s| => WorkData.FeedbackSite(s[k].site, s[k].count))
}

lemma AsFeedbackSitesCons(x: FeedbackSite, rest: seq<FeedbackSite>)
  ensures AsFeedbackSites([x] + rest) == [WorkData.FeedbackSite(x.site, x.count)] + AsFeedbackSites(rest)
{
}

lemma OpenSitesFromMatchesModel(sites: seq<FeedbackSite>, i: nat)
  ensures AsFeedbackSites(openSitesFrom(sites, i)) == WorkData.OpenSitesFrom(AsFeedbackSites(sites), i)
  decreases |sites| - i
{
  if i < |sites| {
    OpenSitesFromMatchesModel(sites, i + 1);
    var rest := openSitesFrom(sites, i + 1);
    if sites[i].count > 0 {
      AsFeedbackSitesCons(sites[i], rest);
    } else {
      assert [] + rest == rest;
    }
  }
}

lemma OpenSitesMatchesModel(sites: seq<FeedbackSite>)
  ensures AsFeedbackSites(openSites(sites)) == WorkData.OpenSites(AsFeedbackSites(sites))
{
  OpenSitesFromMatchesModel(sites, 0);
}

lemma FeedbackOrderMatchesModel(countA: int, countB: int, siteA: string, siteB: string)
  ensures feedbackOrder(countA, countB, siteA, siteB) == WorkData.FeedbackOrder(countA, countB, siteA, siteB)
{
  CompareTextMatchesModel(siteA, siteB);
}

lemma FeedbackTotalFromMatchesModel(sites: seq<FeedbackSite>, i: nat)
  ensures feedbackTotalFrom(sites, i) == WorkData.FeedbackTotalFrom(AsFeedbackSites(sites), i)
  decreases |sites| - i
{
  if i < |sites| { FeedbackTotalFromMatchesModel(sites, i + 1); }
}

lemma FeedbackTotalMatchesModel(sites: seq<FeedbackSite>)
  ensures feedbackTotal(sites) == WorkData.FeedbackTotal(AsFeedbackSites(sites))
{
  FeedbackTotalFromMatchesModel(sites, 0);
}

lemma FeedbackSourceOfMatchesModel(read: bool, hasPrevious: bool)
  ensures feedbackSource(read, hasPrevious) == FeedbackSource.read <==> WorkData.FeedbackSourceOf(read, hasPrevious) == WorkData.ReadNow
  ensures feedbackSource(read, hasPrevious) == FeedbackSource.kept <==> WorkData.FeedbackSourceOf(read, hasPrevious) == WorkData.KeptLast
  ensures feedbackSource(read, hasPrevious) == FeedbackSource.absent <==> WorkData.FeedbackSourceOf(read, hasPrevious) == WorkData.NoFeedback
{
}

// ---------------------------------------------------------------- feedback items (GH91)

lemma FeedbackPrefixMatchesModel(fromSite: bool, site: string)
  ensures feedbackPrefix(fromSite, site) == WorkData.FeedbackPrefix(fromSite, site)
{
}

lemma FeedbackIdMatchesModel(fromSite: bool, site: string, uid: string)
  ensures feedbackId(fromSite, site, uid) == WorkData.FeedbackId(fromSite, site, uid)
{
}

lemma SiteHubMatchesModel(siteId: string)
  ensures siteHub(siteId) == WorkData.SiteHub(siteId)
{
  IsIdTextMatchesModel(siteId);
}

lemma ReportCheckMatchesModel(siteId: string, created: string, updated: string)
  ensures reportCheck(siteId, created, updated) == ReportCheck.ok <==> WorkData.ReportCheckOf(siteId, created, updated) == WorkData.ReportOk
  ensures reportCheck(siteId, created, updated) == ReportCheck.site <==> WorkData.ReportCheckOf(siteId, created, updated) == WorkData.BadSite
  ensures reportCheck(siteId, created, updated) == ReportCheck.date <==> WorkData.ReportCheckOf(siteId, created, updated) == WorkData.BadDate
{
  SiteHubMatchesModel(siteId);
  WhenOfMatchesModel(created);
  WhenOfMatchesModel(updated);
  IsWhenTextMatchesModel(whenOf(created));
  IsWhenTextMatchesModel(whenOf(updated));
}

lemma NeedsUrlMatchesModel(source: string)
  ensures needsUrl(source) == WorkData.NeedsUrl(source)
{
}

lemma ReviewOfMatchesModel(reviewCd: int)
  ensures reviewOf(reviewCd) == WorkData.ReviewOf(reviewCd)
{
}

lemma FeedbackStatusMatchesModel(reviewCd: int)
  ensures feedbackStatus(reviewCd) == WorkData.FeedbackStatus(reviewCd)
{
}

lemma IsGoneReportMatchesModel(id: string, prefix: string, read: bool, listed: bool)
  ensures isGoneReport(id, prefix, read, listed) == WorkData.IsGoneReport(id, prefix, read, listed)
{
  IsClosedItemMatchesModel(id, prefix, listed);
}

lemma WithLinksFromMatchesModel(acc: seq<string>, links: seq<string>, i: nat)
  ensures withLinksFrom(acc, links, i) == WorkData.L.AppendNew(acc, links, i)
  decreases |links| - i
{
  if i < |links| {
    HoldsMatchesModel(acc, links[i]);
    WithLinksFromMatchesModel(if links[i] in acc then acc else acc + [links[i]], links, i + 1);
  }
}

lemma WithLinksMatchesModel(derived: seq<string>, links: seq<string>)
  ensures withLinks(derived, links) == WorkData.L.AppendNew(derived, links, 0)
{
  WithLinksFromMatchesModel(derived, links, 0);
}

lemma LinkTargetsFromMatchesModel(derived: seq<string>, acc: seq<string>, links: seq<string>, i: nat)
  ensures linkTargetsFrom(derived, acc, links, i) == WorkData.L.NewItems(derived, acc, links, i)
  decreases |links| - i
{
  if i < |links| {
    HoldsMatchesModel(derived, links[i]);
    HoldsMatchesModel(acc, links[i]);
    var next := if links[i] in derived || links[i] in acc then acc else acc + [links[i]];
    LinkTargetsFromMatchesModel(derived, next, links, i + 1);
  }
}

lemma LinkTargetsMatchesModel(derived: seq<string>, links: seq<string>)
  ensures linkTargets(derived, links) == WorkData.L.NewItems(derived, [], links, 0)
{
  LinkTargetsFromMatchesModel(derived, [], links, 0);
}

lemma IsDateTimeMatchesModel(s: string)
  ensures isDateTime(s) == WorkData.US.SqlDateTimeShape(s)
{
  DayPartMatchesModel(s);
  DigitsAtMatchesModel(s, 11, 2);
  DigitsAtMatchesModel(s, 14, 2);
  DigitsAtMatchesModel(s, 17, 2);
  WorkData.SqlShapeIsParts(s);
}

lemma WhenOfMatchesModel(s: string)
  ensures whenOf(s) == WorkData.WhenOf(s)
{
  IsDateTimeMatchesModel(s);
}

lemma FeedbackTitleMatchesModel(kind: string, question: string)
  ensures feedbackTitle(kind, question) == WorkData.FeedbackTitle(kind, question)
{
  OneLineMatchesModel(question);
  TrimMatchesModel(oneLine(question));
}
