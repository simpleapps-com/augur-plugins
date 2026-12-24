// Links scripts/rules.ts (its proved .dfy) to the model, models/Marketplace.dfy: every exported
// rule decides exactly what the model says. The code reads code units in place; the model reads
// slices.
include "../../scripts/rules.dfy"
include "../Marketplace.dfy"

// augur-formal, from the sources the models include (wiki Proofs).
import FormalUtils = AugurFormal.Utils
import FormalCode = AugurFormal.CodeScans
import FormalWords = AugurFormal.WordScan
import FormalCalVer = AugurFormal.CalVer
import FormalIds = AugurFormal.UtilsIdText
import FormalDigits = AugurFormal.Digits
import FormalF = AugurFormal.Foundation
import FormalScanInstances = AugurFormal.UtilsScanInstances
import FormalScans = AugurFormal.UtilsScans
import FormalTexts = AugurFormal.UtilsTextFacts

// ---------------------------------------------------------------- words, lines, added lines

lemma IsWhiteUnitMatchesModel(c: int)
  ensures isWhiteUnit(c) == FormalF.JsSpaceCode(c)
{
}

lemma WordsFromMatchesModel(s: string, i: nat, inWord: bool)
  requires i <= |s|
  ensures wordsFrom(s, i, inWord) == Marketplace.WordsFrom(s, i, inWord)
  decreases |s| - i
{
  if i < |s| {
    IsWhiteUnitMatchesModel(s[i] as int);
    WordsFromMatchesModel(s, i + 1, false);
    WordsFromMatchesModel(s, i + 1, true);
  }
}

lemma WordCountMatchesModel(s: string)
  ensures wordCount(s) == Marketplace.WordCount(s)
{
  WordsFromMatchesModel(s, 0, false);
}

lemma ClaudeMdFitMatchesModel(lines: nat)
  ensures claudeMdFit(lines) == fits <==> Marketplace.ClaudeMdFit(lines) == Marketplace.Fits
  ensures claudeMdFit(lines) == near <==> Marketplace.ClaudeMdFit(lines) == Marketplace.Near
  ensures claudeMdFit(lines) == over <==> Marketplace.ClaudeMdFit(lines) == Marketplace.Over
{
}

lemma HoldsLineMatchesModel(lines: seq<string>, x: string, i: nat)
  requires i <= |lines|
  ensures holdsLine(lines, x, i) == (x in lines[i..])
  decreases |lines| - i
{
  if i < |lines| {
    HoldsLineMatchesModel(lines, x, i + 1);
    assert lines[i..] == [lines[i]] + lines[i + 1..];
  }
}

// ---------------------------------------------------------------- LemmaScript-files.txt

lemma ListedFileMatchesModel(line: string)
  ensures listedFile(line) == Marketplace.ListedFile(line)
{
  forall c: int ensures isWhiteUnit(c) == FormalF.JsSpaceCode(c) { IsWhiteUnitMatchesModel(c); }
  ScanEndMatchesModel(line, 0, isWhiteUnit);
  var a := AugurFormal.Scans.ScanEnd(line, 0, isWhiteUnit);
  Marketplace.ListedFileInPlace(line, a);
  ScanEndMatchesModel(line, a, isNotWhiteUnit);
  FormalUtils.WordEndScan(line, a);
  AugurFormal.Scans.ScanEndIs(line, a, FormalUtils.WordEnd(line, a), isNotWhiteUnit);
}

// ---------------------------------------------------------------- frontmatter

lemma WhiteIsJsSpace()
  ensures forall c: int :: isWhiteUnit(c) == FormalF.JsSpaceCode(c)
{
  forall c: int ensures isWhiteUnit(c) == FormalF.JsSpaceCode(c) { IsWhiteUnitMatchesModel(c); }
}

lemma FrontmatterEndMatchesModel(text: string)
  ensures frontmatterEnd(text) == Marketplace.FrontmatterEnd(text)
{
  IndexFromIsPackages(text, "\n---", 4);
}

lemma SpaceRunEndIsScan(s: string, i: nat)
  requires i <= |s|
  ensures scanEnd(s, i, isWhiteUnit) == FormalUtils.SpaceRunEnd(s, i)
{
  WhiteIsJsSpace();
  FormalScans.SpaceRunEndSpaces(s, i);
  ScanEndMatchesModel(s, i, isWhiteUnit);
  AugurFormal.Scans.ScanEndIs(s, i, FormalUtils.SpaceRunEnd(s, i), isWhiteUnit);
}

lemma FieldColonMatchesModel(line: string)
  ensures fieldColon(line) == Marketplace.FieldColon(line)
{
  ScanEndMatchesModel(line, 0, isKeyCode);
  AugurFormal.Scans.ScanEndAgree(line, 0, isKeyCode, Marketplace.KeyCode);
  var k := AugurFormal.Scans.ScanEnd(line, 0, Marketplace.KeyCode);
  if 0 < k < |line| && line[k] == ':' {
    SpaceRunEndIsScan(line, k + 1);
    var a := FormalUtils.SpaceRunEnd(line, k + 1);
    ScanEndMatchesModel(line, a, isNotLineEnd);
    AugurFormal.Scans.ScanReaches(line, a, |line|, isNotLineEnd);
  }
}

lemma TrimEndFromFacts(s: string, j: nat, lo: nat)
  requires lo <= j <= |s|
  ensures lo <= trimEndFrom(s, j, lo) <= j
  ensures forall k :: trimEndFrom(s, j, lo) <= k < j ==> isWhiteUnit(s[k] as int)
  ensures trimEndFrom(s, j, lo) == lo || !isWhiteUnit(s[trimEndFrom(s, j, lo) - 1] as int)
  decreases j
{
  if j > lo && isWhiteUnit(s[j - 1] as int) { TrimEndFromFacts(s, j - 1, lo); }
}

lemma TrimWhiteMatchesModel(s: string)
  ensures trimWhite(s) == FormalUtils.Trim(s)
{
  WhiteIsJsSpace();
  ScanEndMatchesModel(s, 0, isWhiteUnit);
  var a := AugurFormal.Scans.ScanEnd(s, 0, isWhiteUnit);
  TrimEndFromFacts(s, |s|, a);
  FormalScans.TrimOf(s, a, trimEndFrom(s, |s|, a));
}

lemma StripQuotesMatchesModel(v: string)
  ensures stripQuotes(v) == Marketplace.StripQuotes(v)
{
}

lemma FieldAtMatchesModel(line: string, k: nat)
  requires k < |line|
  ensures fieldAt(line, k).key == Marketplace.FieldAt(line, k).key
  ensures fieldAt(line, k).value == Marketplace.FieldAt(line, k).value
{
  SpaceRunEndIsScan(line, k + 1);
  var a := FormalUtils.SpaceRunEnd(line, k + 1);
  assert line[a..|line|] == line[a..];
  StripQuotesMatchesModel(line[a..]);
  TrimWhiteMatchesModel(Marketplace.StripQuotes(line[a..]));
  assert fieldAt(line, k).value == trimWhite(stripQuotes(line[a..|line|]));
}

function AsFields(fs: seq<FmField>): seq<Marketplace.FrontField>
{
  if |fs| == 0 then [] else [Marketplace.FrontField(fs[0].key, fs[0].value)] + AsFields(fs[1..])
}

lemma AsFieldsAppends(a: seq<FmField>, b: seq<FmField>)
  ensures AsFields(a + b) == AsFields(a) + AsFields(b)
{
  if |a| == 0 {
    assert a + b == b;
  } else {
    assert (a + b)[0] == a[0];
    assert (a + b)[1..] == a[1..] + b;
    AsFieldsAppends(a[1..], b);
  }
}

lemma CodeIndexFromIsPackages(s: string, c: int, i: nat)
  ensures codeIndexFrom(s, c, i) == FormalUtils.IndexOfCode(s, c, i)
  decreases |s| - i
{
  if i < |s| && s[i] as int != c { CodeIndexFromIsPackages(s, c, i + 1); }
}

// One line's field, or none: the code's and the model's agree.
lemma LineFieldMatchesModel(line: string)
  ensures AsFields(if fieldColon(line) >= 0 then [fieldAt(line, fieldColon(line))] else []) ==
    (if Marketplace.FieldColon(line) >= 0 then [Marketplace.FieldAt(line, Marketplace.FieldColon(line))] else [])
{
  FieldColonMatchesModel(line);
  var c := Marketplace.FieldColon(line);
  if c >= 0 { FieldAtMatchesModel(line, c); }
}

lemma FieldsFromMatchesModel(body: string, j: nat)
  requires j <= |body|
  ensures AsFields(fieldsFrom(body, j)) == Marketplace.FieldsOf(FormalUtils.SplitCodeFrom(body, 10, j))
  decreases |body| - j
{
  // Only the definitions this step walks through; each line's field comes from the lemmas above.
  hide *;
  reveal fieldsFrom, fieldsFrom_fun_spec, Marketplace.FieldsOf, FormalUtils.SplitCodeFrom, FormalUtils.IndexOfCode, AsFields;
  CodeIndexFromIsPackages(body, 10, j);
  var k := FormalUtils.IndexOfCode(body, 10, j);
  var end := if k < 0 then |body| else k;
  var line := body[j..end];
  LineFieldMatchesModel(line);
  FieldColonMatchesModel(line);
  var here: seq<FmField> := if fieldColon(line) >= 0 then [fieldAt(line, fieldColon(line))] else [];
  var modelHere := if Marketplace.FieldColon(line) >= 0 then [Marketplace.FieldAt(line, Marketplace.FieldColon(line))] else [];
  assert AsFields(here) == modelHere;
  var rest := FormalUtils.SplitCodeFrom(body, 10, j);
  // Each side unfolds one line: the code's spec, then the split and FieldsOf.
  assert fieldsFrom(body, j) == here + fieldsFrom(body, end + 1);
  if k < 0 {
    assert line == body[j..];
    assert rest == [line];
    assert fieldsFrom(body, |body| + 1) == [];
    assert Marketplace.FieldsOf(rest) == modelHere + Marketplace.FieldsOf(rest[1..]);
    assert rest[1..] == [];
    assert here + [] == here;
  } else {
    var after := FormalUtils.SplitCodeFrom(body, 10, k + 1);
    assert rest == [line] + after;
    assert rest[1..] == after;
    assert Marketplace.FieldsOf(rest) == modelHere + Marketplace.FieldsOf(after);
    FieldsFromMatchesModel(body, k + 1);
    AsFieldsAppends(here, fieldsFrom(body, k + 1));
  }
}

lemma FrontmatterFieldsMatchesModel(text: string)
  ensures AsFields(frontmatterFields(text)) == Marketplace.FrontmatterFields(text)
{
  FrontmatterEndMatchesModel(text);
  var e := Marketplace.FrontmatterEnd(text);
  if e >= 0 { FieldsFromMatchesModel(text[4..e], 0); }
}

// ---------------------------------------------------------------- hook files

lemma HookFilesFromMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures hookFilesFrom(s, i) == Marketplace.HookFilesFrom(s, i)
  decreases |s| - i
{
  if i < |s| {
    var start := i + |Marketplace.RootPrefix|;
    if start <= |s| {
      WhiteIsJsSpace();
      ScanEndMatchesModel(s, start, isPathCode);
      AugurFormal.Scans.ScanEndAgree(s, start, isPathCode, Marketplace.PathCode);
    }
    var e := if start <= |s| && s[i..start] == Marketplace.RootPrefix then AugurFormal.Scans.ScanEnd(s, start, Marketplace.PathCode) else start;
    if e > start {
      HookFilesFromMatchesModel(s, e);
    } else {
      HookFilesFromMatchesModel(s, i + 1);
    }
  }
}

lemma HookFilesMatchesModel(text: string)
  ensures hookFiles(text) == Marketplace.HookFilesFrom(text, 0)
{
  HookFilesFromMatchesModel(text, 0);
}

// ---------------------------------------------------------------- Skill("X") in a command

lemma IndexFromIsPackages(s: string, w: string, i: nat)
  ensures indexFrom(s, w, i) == FormalUtils.IndexOfFrom(s, w, i)
  decreases |s| - i
{
  if i + |w| <= |s| && s[i..i + |w|] != w { IndexFromIsPackages(s, w, i + 1); }
}

lemma NoFencesFromMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures noFencesFrom(s, i) == Marketplace.NoFencesFrom(s, i)
  decreases |s| - i
{
  if i < |s| {
    IndexFromIsPackages(s, "```", i + 3);
    var e := FormalUtils.IndexOfFrom(s, "```", i + 3);
    if i + 3 <= |s| && s[i..i + 3] == "```" && e >= 0 {
      NoFencesFromMatchesModel(s, e + 3);
    } else {
      NoFencesFromMatchesModel(s, i + 1);
    }
  }
}

lemma NoInlineFromMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures noInlineFrom(s, i) == Marketplace.NoInlineFrom(s, i)
  decreases |s| - i
{
  if i < |s| {
    IndexFromIsPackages(s, "`", i + 1);
    var e := FormalUtils.IndexOfFrom(s, "`", i + 1);
    var tick := (s[i] as int) == 96;
    assert tick <==> s[i] == '`';
    if tick && e >= 0 {
      NoInlineFromMatchesModel(s, e + 1);
      assert noInlineFrom(s, i) == noInlineFrom(s, e + 1);
      assert Marketplace.NoInlineFrom(s, i) == Marketplace.NoInlineFrom(s, e + 1);
    } else {
      NoInlineFromMatchesModel(s, i + 1);
      assert noInlineFrom(s, i) == s[i..i + 1] + noInlineFrom(s, i + 1);
      assert Marketplace.NoInlineFrom(s, i) == s[i..i + 1] + Marketplace.NoInlineFrom(s, i + 1);
    }
  }
}

lemma ProseOfMatchesModel(text: string)
  ensures proseOf(text) == Marketplace.ProseOf(text)
{
  NoFencesFromMatchesModel(text, 0);
  NoInlineFromMatchesModel(Marketplace.NoFencesFrom(text, 0), 0);
}

lemma QuoteEndMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures quoteEnd(s, i) == AugurFormal.Scans.ScanEnd(s, i, Marketplace.NotQuoteCode)
  decreases |s| - i
{
  if i < |s| && Marketplace.NotQuoteCode(s[i] as int) { QuoteEndMatchesModel(s, i + 1); }
}

lemma RefEndMatchesModel(s: string, i: nat)
  requires i < |s|
  ensures refEnd(s, i) == Marketplace.RefEnd(s, i)
{
  if i + 7 <= |s| { QuoteEndMatchesModel(s, i + 7); }
}

lemma SkillRefsFromMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures skillRefsFrom(s, i) == Marketplace.SkillRefsFrom(s, i)
  decreases |s| - i
{
  if i < |s| {
    RefEndMatchesModel(s, i);
    var e := Marketplace.RefEnd(s, i);
    if e >= 0 { SkillRefsFromMatchesModel(s, e + 2); } else { SkillRefsFromMatchesModel(s, i + 1); }
  }
}

lemma SkillRefsMatchesModel(text: string)
  ensures skillRefs(text) == Marketplace.SkillRefsFrom(Marketplace.ProseOf(text), 0)
{
  ProseOfMatchesModel(text);
  SkillRefsFromMatchesModel(Marketplace.ProseOf(text), 0);
}

lemma SkillNameOfMatchesModel(ref: string)
  ensures skillNameOf(ref) == Marketplace.SkillNameOf(ref)
{
  IndexFromIsPackages(ref, ":", 0);
  var c := FormalUtils.IndexOfFrom(ref, ":", 0);
  if c >= 0 { IndexFromIsPackages(ref, ":", c + 1); }
}

// ---------------------------------------------------------------- shared blocks

function AsShared(bs: seq<SharedBlock>): seq<Marketplace.Shared>
{
  if |bs| == 0 then [] else [Marketplace.Shared(bs[0].name, bs[0].body)] + AsShared(bs[1..])
}

lemma AsSharedAppends(a: seq<SharedBlock>, b: seq<SharedBlock>)
  ensures AsShared(a + b) == AsShared(a) + AsShared(b)
{
  if |a| == 0 {
    assert a + b == b;
  } else {
    assert (a + b)[0] == a[0];
    assert (a + b)[1..] == a[1..] + b;
    AsSharedAppends(a[1..], b);
  }
}

lemma SharedNameEndMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures sharedNameEnd(s, i) == AugurFormal.Scans.ScanEnd(s, i, Marketplace.SharedNameCode)
  decreases |s| - i
{
  if i < |s| && Marketplace.SharedNameCode(s[i] as int) { SharedNameEndMatchesModel(s, i + 1); }
}

lemma OpenEndMatchesModel(s: string, i: nat)
  requires i < |s|
  ensures openEnd(s, i) == Marketplace.OpenEnd(s, i)
{
  if i + 12 <= |s| { SharedNameEndMatchesModel(s, i + 12); }
}

lemma SharedFromMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures AsShared(sharedFrom(s, i)) == Marketplace.SharedFrom(s, i)
  decreases |s| - i
{
  if i < |s| {
    OpenEndMatchesModel(s, i);
    var n := Marketplace.OpenEnd(s, i);
    if n >= 0 {
      var name := s[i + 12..n];
      var tag := "<!-- /shared:" + name + " -->";
      IndexFromIsPackages(s, tag, n + 4);
      var close := FormalUtils.IndexOfFrom(s, tag, n + 4);
      if close >= 0 {
        var next := close + 13 + |name| + 4;
        var block := SharedBlock(name, s[n + 4..close]);
        assert sharedFrom(s, i) == [block] + sharedFrom(s, next);
        assert Marketplace.SharedFrom(s, i) ==
          [Marketplace.Shared(name, s[n + 4..close])] + Marketplace.SharedFrom(s, next);
        SharedFromMatchesModel(s, next);
        AsSharedAppends([block], sharedFrom(s, next));
        assert AsShared([block]) == [Marketplace.Shared(name, s[n + 4..close])];
      } else {
        assert sharedFrom(s, i) == sharedFrom(s, i + 1);
        assert Marketplace.SharedFrom(s, i) == Marketplace.SharedFrom(s, i + 1);
        SharedFromMatchesModel(s, i + 1);
      }
    } else {
      assert sharedFrom(s, i) == sharedFrom(s, i + 1);
      assert Marketplace.SharedFrom(s, i) == Marketplace.SharedFrom(s, i + 1);
      SharedFromMatchesModel(s, i + 1);
    }
  }
}

lemma SharedBlocksMatchesModel(text: string)
  ensures AsShared(sharedBlocks(text)) == Marketplace.SharedFrom(text, 0)
{
  SharedFromMatchesModel(text, 0);
}

lemma SpaceEndMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures spaceEnd(s, i) == FormalUtils.SpaceRunEnd(s, i)
{
  SpaceEndIsScan(s, i);
  FormalScanInstances.SpaceRunEndIsScanEnd(s, i);
}

lemma SpaceEndIsScan(s: string, i: nat)
  requires i <= |s|
  ensures spaceEnd(s, i) == AugurFormal.Scans.ScanEnd(s, i, FormalF.JsSpaceCode)
  decreases |s| - i
{
  if i < |s| {
    IsWhiteUnitMatchesModel(s[i] as int);
    if FormalF.JsSpaceCode(s[i] as int) { SpaceEndIsScan(s, i + 1); }
  }
}

lemma MarkerEndMatchesModel(s: string, i: nat)
  requires i < |s|
  ensures markerEnd(s, i) == Marketplace.MarkerEnd(s, i)
{
  if i + 4 <= |s| { SpaceEndMatchesModel(s, i + 4); }
}

lemma MarkerCountFromMatchesModel(s: string, i: nat)
  requires i <= |s|
  ensures markerCountFrom(s, i) == Marketplace.MarkerCountFrom(s, i)
  decreases |s| - i
{
  if i < |s| {
    MarkerEndMatchesModel(s, i);
    var e := Marketplace.MarkerEnd(s, i);
    if e < 0 { MarkerCountFromMatchesModel(s, i + 1); } else { MarkerCountFromMatchesModel(s, e); }
  }
}

lemma SharedMarkersMatchesModel(text: string)
  ensures sharedMarkers(text) == Marketplace.MarkerCountFrom(text, 0)
{
  MarkerCountFromMatchesModel(text, 0);
}

lemma AsSharedKeepsLength(bs: seq<SharedBlock>)
  ensures |AsShared(bs)| == |bs|
  decreases |bs|
{
  if |bs| > 0 { AsSharedKeepsLength(bs[1..]); }
}

lemma MarkersPairedMatchesModel(text: string)
  ensures markersPaired(text) == Marketplace.MarkersPaired(text)
{
  MarkerCountFromMatchesModel(text, 0);
  SharedFromMatchesModel(text, 0);
  AsSharedKeepsLength(sharedFrom(text, 0));
}

lemma IsAddedMatchesModel(line: string, generated: seq<string>)
  ensures isAdded(line, generated) == Marketplace.IsAdded(line, generated)
{
  HoldsLineMatchesModel(generated, line, 0);
  assert generated[0..] == generated;
}

// ---------------------------------------------------------------- scans
// The one induction in this file: the code's scan is the model's, for any test. Every rule
// below reuses it and the model's general scan lemmas (ScanReaches, ScanEndAgree).

lemma ScanEndMatchesModel(s: string, i: nat, ok: int -> bool)
  requires i <= |s|
  ensures scanEnd(s, i, ok) == AugurFormal.Scans.ScanEnd(s, i, ok)
  decreases |s| - i
{
  if i < |s| { ScanEndMatchesModel(s, i + 1, ok); }
}

// ---------------------------------------------------------------- CalVer
// The model is augur-formal's `CalVer`, which reads digits as characters; the code reads codes,
// and `Digits.AllDigitsByCode` says the two agree.

lemma YearPartMatchesModel(s: string)
  requires |s| >= 8
  ensures yearPart(s) <==> (FormalCalVer.YearText(s[..4]) && s[4] == '.')
{
  ScanEndMatchesModel(s, 1, isDigitCode);
  AugurFormal.Scans.ScanReaches(s, 1, 4, isDigitCode);
  FormalDigits.AllDigitsByCode(s[..4]);
}

lemma SeqFromMatchesModel(s: string, a: nat)
  requires a < |s|
  ensures seqFrom(s, a) <==> FormalIds.IdText(s[a..])
{
  ScanEndMatchesModel(s, a + 1, isDigitCode);
  AugurFormal.Scans.ScanReaches(s, a + 1, |s|, isDigitCode);
  var q := s[a..];
  FormalDigits.AllDigitsByCode(q);
  if FormalIds.IdText(q) {
    forall k | a + 1 <= k < |s| ensures isDigitCode(s[k] as int) { assert s[k] == q[k - a]; }
  }
}

lemma ShortMonthMatchesModel(s: string)
  requires |s| >= 8
  ensures shortMonth(s) <==> (s[6] == '.' && FormalCalVer.MonthText(s[5..6]) && FormalIds.IdText(s[7..]))
{
  SeqFromMatchesModel(s, 7);
}

lemma LongMonthMatchesModel(s: string)
  requires |s| >= 8
  ensures longMonth(s) <==> (|s| >= 9 && s[7] == '.' && FormalCalVer.MonthText(s[5..7]) && FormalIds.IdText(s[8..]))
{
  if |s| >= 9 { SeqFromMatchesModel(s, 8); }
}

lemma IsCalVerMatchesModel(s: string)
  ensures isCalVer(s) == FormalCalVer.IsCalVer(s)
{
  if |s| >= 8 {
    YearPartMatchesModel(s);
    ShortMonthMatchesModel(s);
    LongMonthMatchesModel(s);
  }
}

// ---------------------------------------------------------------- skills

lemma IsSkillKeyMatchesModel(k: string)
  ensures isSkillKey(k) == Marketplace.IsSkillKey(k)
{
}

lemma IsSkillNameMatchesModel(n: string)
  ensures isSkillName(n) == Marketplace.IsSkillName(n)
{
  if |n| >= 1 {
    ScanEndMatchesModel(n, 1, isNameCode);
    AugurFormal.Scans.ScanReaches(n, 1, |n|, isNameCode);
  }
}

// The code's search is augur-formal's IncludesFrom.
lemma OccursFromMatchesModel(s: string, w: string, i: nat)
  requires i <= |s|
  ensures occursFrom(s, w, i) == FormalUtils.IncludesFrom(s, w, i)
  decreases |s| - i
{
  FormalTexts.IncludesFromStep(s, w, i);
  if i < |s| { OccursFromMatchesModel(s, w, i + 1); }
}

lemma IsReservedNameMatchesModel(n: string)
  ensures isReservedName(n) == Marketplace.IsReservedName(n)
{
  OccursFromMatchesModel(n, "anthropic", 0);
  OccursFromMatchesModel(n, "claude", 0);
}

lemma HasHelpSectionMatchesModel(text: string)
  ensures hasHelpSection(text) == Marketplace.HasHelpSection(text)
{
  OccursFromMatchesModel(text, "<!-- shared:help -->\n## Help\n", 0);
}

lemma HintListsHelpMatchesModel(hint: string)
  ensures hintListsHelp(hint) == Marketplace.HintListsHelp(hint)
{
  OccursFromMatchesModel(hint, " | help]", 0);
  OccursFromMatchesModel(hint, "[help]", 0);
}

lemma SameDescriptionMatchesModel(command: string, skill: string)
  ensures sameDescription(command, skill) == Marketplace.SameDescription(command, skill)
{
}

lemma DescriptionFitsMatchesModel(length: nat)
  ensures descriptionFits(length) == Marketplace.DescriptionFits(length)
{
}

lemma BudgetOfMatchesModel(words: nat)
  ensures budgetOf(words) == fits <==> Marketplace.BudgetOf(words) == Marketplace.Fits
  ensures budgetOf(words) == near <==> Marketplace.BudgetOf(words) == Marketplace.Near
  ensures budgetOf(words) == over <==> Marketplace.BudgetOf(words) == Marketplace.Over
{
}

// ---------------------------------------------------------------- connectors

lemma IsAugurUrlMatchesModel(u: string)
  ensures isAugurUrl(u) == Marketplace.IsAugurUrl(u)
{
  if |u| >= 8 {
    ScanEndMatchesModel(u, 8, isNameCode);
    AugurFormal.Scans.ScanEndAgree(u, 8, isNameCode, Marketplace.NameCode);
  }
}

lemma IsVendorUrlMatchesModel(u: string)
  ensures isVendorUrl(u) == Marketplace.IsVendorUrl(u)
{
}

lemma IsConnectorUrlMatchesModel(u: string)
  ensures isConnectorUrl(u) == Marketplace.IsConnectorUrl(u)
{
  IsAugurUrlMatchesModel(u);
  IsVendorUrlMatchesModel(u);
}

// ---------------------------------------------------------------- LSP plugins (GH36)

lemma IsSecretKeyMatchesModel(k: string)
  ensures isSecretKey(k) == Marketplace.IsSecretKey(k)
{
}

lemma IsLspCommandMatchesModel(c: string)
  ensures isLspCommand(c) == Marketplace.IsLspCommand(c)
{
  ScanEndMatchesModel(c, 0, isNonSpaceCode);
  AugurFormal.Scans.ScanEndAgree(c, 0, isNonSpaceCode, Marketplace.NonSpaceCode);
}

// ---------------------------------------------------------------- proof escapes
// The code reads code units by number; augur-formal's CodeScans reads characters and builds the
// blanks with Spaces. Each lemma below is one induction mirroring the model's recursion.

lemma CharLiteralAtMatchesModel(s: string, i: nat)
  requires i < |s|
  ensures charLiteralAt(s, i) == FormalCode.CharLiteralAt(s, i)
{
}

lemma CodeFromMatchesModel(s: string, i: nat, inString: bool)
  ensures codeFrom(s, i, inString) == FormalCode.CodeFrom(s, i, inString)
  decreases |s| - i
{
  if i < |s| {
    CharLiteralAtMatchesModel(s, i);
    assert FormalUtils.Spaces(1) == " ";
    assert FormalUtils.Spaces(2) == "  ";
    assert FormalUtils.Spaces(3) == "   ";
    assert FormalUtils.Spaces(4) == "    ";
    assert s[i..i + 1] == [s[i]];
    CodeFromMatchesModel(s, i + 1, true);
    CodeFromMatchesModel(s, i + 1, false);
    CodeFromMatchesModel(s, i + 2, true);
    CodeFromMatchesModel(s, i + 3, false);
    CodeFromMatchesModel(s, i + 4, false);
  }
}

lemma WordAtMatchesModel(s: string, w: string, i: nat)
  ensures wordAt(s, w, i) == FormalWords.WordAt(s, w, i)
{
}

lemma WordFromMatchesModel(s: string, w: string, i: nat)
  ensures wordFrom(s, w, i) == FormalWords.HasWordFrom(s, w, i)
  decreases |s| - i
{
  WordAtMatchesModel(s, w, i);
  if i + |w| <= |s| {
    WordFromMatchesModel(s, w, i + 1);
    if FormalWords.HasWordFrom(s, w, i) && !FormalWords.WordAt(s, w, i) {
      var k :| i <= k <= |s| && FormalWords.WordAt(s, w, k);
      assert i + 1 <= k;
    }
  }
}

lemma OccursFromIsIndexOf(s: string, x: string, i: nat)
  ensures occursFrom(s, x, i) <==> FormalUtils.IndexOfFrom(s, x, i) != -1
  decreases |s| - i
{
  if i + |x| <= |s| { OccursFromIsIndexOf(s, x, i + 1); }
}

lemma EscapesProofMatchesModel(line: string)
  ensures escapesProof(line) == Marketplace.EscapesProof(line)
{
  var code := codeFrom(line, 0, false);
  CodeFromMatchesModel(line, 0, false);
  WordFromMatchesModel(code, "assume", 0);
  WordFromMatchesModel(code, "expect", 0);
  OccursFromIsIndexOf(code, "{:axiom}", 0);
  OccursFromIsIndexOf(code, "{:verify false}", 0);
  OccursFromIsIndexOf(code, "{:trusted}", 0);
}
