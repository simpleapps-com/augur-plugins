// The model of the work scripts (plugins/simpleapps-work-pane/scripts): what each decision about
// work/ means. Hand-written Dafny. `scripts/work-rules.ts` is proved with LemmaScript and linked to
// it in `models/links/work-data-rules.dfy`. Nothing is generated from this file.
//
// Each rule keeps the behaviour of the work scripts it replaces (GH #14), whose decisions were
// regexes: the reference grammar, comment headings, frontmatter YAML, and field formats. Here each
// regex is spelled as the leftmost, greedy match JavaScript makes, over UTF-16 code units
// (lemmascript.json "javascript-utf16"). The lemmas at the end of each section are the guarantees
// work/ relies on. Every scan is a case of augur-formal's general ones (`Scans`), proved once there.

include "Library.dfy"
include "FormalFacts.dfy"
include "Basecamp.dfy"

module WorkData {
  import Basecamp
  import opened Scans = AugurFormal.Scans
  import FF = FormalFacts
  import F = AugurFormal.Foundation
  import U = AugurFormal.Utils
  import FT = AugurFormal.FoundationText
  import US = AugurFormal.UtilsShapes
  import TF = AugurFormal.TextForms
  import DT = AugurFormal.DigitTexts
  import D = AugurFormal.Digits
  import L = AugurFormal.Lists
  import SI = AugurFormal.UtilsScanInstances
  import TS = AugurFormal.Timestamps
  import Du = AugurFormal.Durations

  // ---------------------------------------------------------------- characters

  // The classes are augur-formal's (`Foundation`): \w WordCode, [A-Za-z] AsciiLetterCode, \s (and
  // what String.prototype.trim removes) JsSpaceCode, a line end (not `.`) LineTerminatorCode,
  // [A-Za-z0-9] AlnumCode. Only the classes the scripts build from them are named here.
  predicate RepoChar(c: int) { F.WordCode(c) || c == 46 || c == 45 }                       // [\w.-]
  predicate Lead(c: int) { F.JsSpaceCode(c) || c == 40 || c == 91 }                        // [\s([]

  lemma LineEndsAreSpace(c: int)
    ensures F.LineTerminatorCode(c) ==> F.JsSpaceCode(c)
  {
  }

  // `.` (not a line end) is augur-formal's UtilsScanInstances.NotLineTerminatorCode.

  // Where the run of characters of a class that starts at i ends: the greedy `[...]*`, each the
  // shared scan with its class.
  function RepoRunEnd(s: string, i: nat): nat
    requires i <= |s|
    ensures i <= RepoRunEnd(s, i) <= |s|
  {
    ScanEnd(s, i, RepoChar)
  }

  // The digit, whitespace and non-whitespace runs are augur-formal's Utils.DigitRunEnd,
  // SpaceRunEnd (also where String.prototype.trim starts) and WordEnd.

  // A run ends where its class stops: everything before is in the class, the end is not.
  lemma RepoRunIsMaximal(s: string, i: nat)
    requires i <= |s|
    ensures forall k :: i <= k < RepoRunEnd(s, i) ==> RepoChar(s[k] as int)
    ensures RepoRunEnd(s, i) == |s| || !RepoChar(s[RepoRunEnd(s, i)] as int)
  {
  }

  // A text of digits is augur-formal's Digits.AllDigits.

  predicate NoLineEnd(s: string)
  {
    forall k :: 0 <= k < |s| ==> !F.LineTerminatorCode(s[k] as int)
  }

  // Lowering is augur-formal's Utils.LowerAscii: A-Z lowered, nothing else changes. Every text
  // lowered here is ASCII.

  // ---------------------------------------------------------------- item ids

  // `gh-<repo>-<n>` in the person's org, else `gh-<owner>.<repo>-<n>`; the name lowered.
  function GithubId(owner: string, repo: string, num: string, org: string): string
  {
    var name := if U.LowerAscii(owner) == U.LowerAscii(org) then repo else owner + "." + repo;
    "gh-" + U.LowerAscii(name) + "-" + num
  }

  function BasecampId(isMessage: bool, num: string): string
  {
    (if isMessage then "bc-message-" else "bc-todo-") + num
  }

  // `#500000014` means a Basecamp todo: todo ids have 9+ digits, issue numbers far fewer.
  function NumberedId(owner: string, repo: string, num: string, org: string): string
  {
    if |num| >= 9 then BasecampId(false, num) else GithubId(owner, repo, num, org)
  }

  datatype GithubParts = GithubParts(ok: bool, owner: string, repo: string, digits: string)

  // `^gh-(.+)-(\d+)$`: greedy `.+` splits at the last hyphen (LastIndexOfCode 45), so the number
  // is what follows it. Then the name splits at its first dot (IndexOfCode 46) into owner and
  // repo; no dot means the person's org.
  function ParseGithubId(id: string, org: string): GithubParts
  {
    if !U.StartsWithAt(id, "gh-", 0) then GithubParts(false, "", "", "")
    else
      var k := U.LastIndexOfCode(id, 45, |id|);
      if k <= 3 then GithubParts(false, "", "", "")
      else
        var digits := id[k + 1..];
        var name := id[3..k];
        if |digits| == 0 || !D.AllDigits(digits) || !NoLineEnd(name) then GithubParts(false, "", "", "")
        else
          var dot := U.IndexOfCode(name, 46, 0);
          if dot < 0 then GithubParts(true, org, name, digits)
          else GithubParts(true, name[..dot], name[dot + 1..], digits)
  }

  function TodoLabel(id: string): string
  {
    if U.StartsWithAt(id, "bc-todo-", 0) then "BC" + id[8..] else id
  }

  lemma FirstDotNone(s: string, i: nat)
    requires i <= |s|
    requires forall k :: i <= k < |s| ==> s[k] != '.'
    ensures U.IndexOfCode(s, 46, i) == -1
  {
    U.IndexOfCodeIsFirst(s, 46, i);
  }

  lemma LastHyphenIs(s: string, j: nat)
    requires j < |s| && s[j] == '-'
    requires forall k :: j < k < |s| ==> s[k] != '-'
    ensures U.LastIndexOfCode(s, 45, |s|) == j
  {
    LastHyphenFrom(s, |s|, j);
  }

  lemma LastHyphenFrom(s: string, i: nat, j: nat)
    requires j < i <= |s| && s[j] == '-'
    requires forall k :: j < k < i ==> s[k] != '-'
    ensures U.LastIndexOfCode(s, 45, i) == j
  {
    FF.LastIndexOfCodeFacts(s, 45, i);
  }

  // An org repo's id parses back: owner the org, the repo lowered, the number as it was.
  lemma GithubIdParsesBack(repo: string, num: string, org: string)
    requires |repo| > 0 && |num| > 0 && D.AllDigits(num) && NoLineEnd(repo)
    requires forall k :: 0 <= k < |repo| ==> repo[k] != '.'
    ensures ParseGithubId(GithubId(org, repo, num, org), org) == GithubParts(true, org, U.LowerAscii(repo), num)
  {
    var name := U.LowerAscii(repo);
    var pre := "gh-" + name + "-";
    var id := pre + num;
    var j := 3 + |name|;
    assert GithubId(org, repo, num, org) == id;
    assert |pre| == j + 1 && id[..j + 1] == pre && id[j + 1..] == num;
    var gh := "gh-" + name;
    assert pre == gh + "-" && gh[3..] == name && pre[..j] == gh;
    assert id[..j] == pre[..j] && id[3..j] == gh[3..];
    assert id[..3] == "gh-" && id[3..j] == name && id[j] == '-';
    NumberHasNoHyphen(id, j + 1, num);
    LastHyphenIs(id, j);
    LowerKeepsShape(repo);
    FirstDotNone(name, 0);
    // ParseGithubId step by step, so the solver does not search for it
    assert U.StartsWithAt(id, "gh-", 0);
    assert U.LastIndexOfCode(id, 45, |id|) == j && j > 3;
    assert id[j + 1..] == num && id[3..j] == name;
    assert |num| > 0 && D.AllDigits(num) && NoLineEnd(name);
    assert U.IndexOfCode(name, 46, 0) == -1;
    assert ParseGithubId(id, org) == GithubParts(true, org, name, num);
  }

  lemma NumberHasNoHyphen(id: string, from: nat, num: string)
    requires from <= |id| && id[from..] == num && D.AllDigits(num)
    ensures forall k :: from <= k < |id| ==> id[k] != '-'
  {
    forall k | from <= k < |id| ensures id[k] != '-' {
      assert id[k] == num[k - from];
      assert F.DigitCode(num[k - from] as int);
    }
  }

  // Lowering keeps a text free of line ends and dots.
  lemma LowerKeepsShape(s: string)
    requires NoLineEnd(s) && forall k :: 0 <= k < |s| ==> s[k] != '.'
    ensures NoLineEnd(U.LowerAscii(s)) && forall k :: 0 <= k < |U.LowerAscii(s)| ==> U.LowerAscii(s)[k] != '.'
  {
    U.LowerAsciiPerChar(s);
    forall k | 0 <= k < |s| ensures !F.LineTerminatorCode(U.LowerAscii(s)[k] as int) && U.LowerAscii(s)[k] != '.' { }
  }

  // ---------------------------------------------------------------- "closes" before a reference
  // `\b(?:close[sd]?|fix(?:e[sd])?|resolve[sd]?)\s*:?\s*$`, ignoring case, on the 24 code units
  // before the reference. The window ends with whitespace, an optional colon and whitespace;
  // what is left must end with a keyword that starts the window or follows a non-word character.

  const Keywords: seq<string> :=
    ["close", "closes", "closed", "fix", "fixes", "fixed", "resolve", "resolves", "resolved"]

  function SpaceStart(s: string, lo: nat, e: nat): nat
    requires lo <= e <= |s|
    ensures lo <= SpaceStart(s, lo, e) <= e
  {
    RunStart(s, lo, e, F.JsSpaceCode)
  }

  predicate KeywordEndsAt(s: string, lo: nat, e: nat, k: string)
    requires lo <= e <= |s|
  {
    |k| <= e - lo &&
    var b := e - |k|;
    U.LowerAscii(s[b..e]) == k && (b == lo || !F.WordCode(s[b - 1] as int))
  }

  predicate ClosesBefore(s: string, start: nat)
    requires start <= |s|
  {
    var lo := if start >= 24 then start - 24 else 0;
    var e1 := SpaceStart(s, lo, start);
    var e := if e1 > lo && s[e1 - 1] == ':' then SpaceStart(s, lo, e1 - 1) else e1;
    exists i :: 0 <= i < |Keywords| && KeywordEndsAt(s, lo, e, Keywords[i])
  }

  // ---------------------------------------------------------------- the five reference forms

  datatype Hit = Hit(ok: bool, end: nat, owner: string, repo: string, num: string, project: string, isMessage: bool)

  const Miss: Hit := Hit(false, 0, "", "", "", "", false)

  // After `https?://` at i (greedy `s?`), or -1.
  function AfterScheme(s: string, i: nat): int
    ensures AfterScheme(s, i) == -1 || i < AfterScheme(s, i) <= |s|
  {
    if !U.StartsWithAt(s, "http", i) then -1
    else
      var j := if U.StartsWithAt(s, "s", i + 4) then i + 5 else i + 4;
      if U.StartsWithAt(s, "://", j) then j + 3 else -1
  }

  // `https?://github.com/<owner>/<repo>/(issues|pull)/<n>` at i.
  function GithubUrlAt(s: string, i: nat): Hit
    requires i <= |s|
    ensures GithubUrlAt(s, i).ok ==> i < GithubUrlAt(s, i).end <= |s|
  {
    var j := AfterScheme(s, i);
    if j < 0 || !U.StartsWithAt(s, "github.com/", j) then Miss
    else
      var a := j + 11;
      var o := RepoRunEnd(s, a);
      if o == a || !U.StartsWithAt(s, "/", o) then Miss
      else
        var r := RepoRunEnd(s, o + 1);
        if r == o + 1 || !U.StartsWithAt(s, "/", r) then Miss
        else
          var k := if U.StartsWithAt(s, "issues/", r + 1) then r + 8 else if U.StartsWithAt(s, "pull/", r + 1) then r + 6 else -1;
          if k < 0 then Miss
          else
            var d := U.DigitRunEnd(s, k);
            if d == k then Miss else Hit(true, d, s[a..o], s[o + 1..r], s[k..d], "", false)
  }

  // `https?://(3.)?basecamp.com/<account>/projects/<project>/(todos|messages)/<n>` at i.
  function BasecampUrlAt(s: string, i: nat): Hit
    requires i <= |s|
    ensures BasecampUrlAt(s, i).ok ==> i < BasecampUrlAt(s, i).end <= |s|
  {
    var j := AfterScheme(s, i);
    if j < 0 then Miss
    else
      var b := if U.StartsWithAt(s, "3.", j) then j + 2 else j;
      if !U.StartsWithAt(s, "basecamp.com/", b) then Miss
      else
        var a := b + 13;
        var d1 := U.DigitRunEnd(s, a);
        if d1 == a || !U.StartsWithAt(s, "/projects/", d1) then Miss
        else
          var p := d1 + 10;
          var d2 := U.DigitRunEnd(s, p);
          if d2 == p || !U.StartsWithAt(s, "/", d2) then Miss
          else
            var n := if U.StartsWithAt(s, "todos/", d2 + 1) then d2 + 7 else if U.StartsWithAt(s, "messages/", d2 + 1) then d2 + 10 else -1;
            if n < 0 then Miss
            else
              var d3 := U.DigitRunEnd(s, n);
              if d3 == n then Miss else Hit(true, d3, "", "", s[n..d3], s[p..d2], U.StartsWithAt(s, "messages/", d2 + 1))
  }

  // A reference may start at q: the text's start (or a line's, multiline `^`), or after `[\s([]`.
  predicate LeadsAt(s: string, q: nat)
    requires q <= |s|
  {
    q == 0 || Lead(s[q - 1] as int)
  }

  // `\b` after the digits.
  predicate EndsWord(s: string, d: nat)
    requires d <= |s|
  {
    d == |s| || !F.WordCode(s[d] as int)
  }

  // `(<owner>/)?<repo>#<n>\b` after a lead; the repo two or more characters, a letter first.
  function IssueRefAt(s: string, q: nat): Hit
    requires q <= |s|
    ensures IssueRefAt(s, q).ok ==> q < IssueRefAt(s, q).end <= |s|
  {
    if !LeadsAt(s, q) then Miss
    else
      var r1 := RepoRunEnd(s, q);
      if r1 == q then Miss
      else
        var hasOwner := U.StartsWithAt(s, "/", r1);
        var rs := if hasOwner then r1 + 1 else q;
        var re := if hasOwner then RepoRunEnd(s, r1 + 1) else r1;
        if re - rs < 2 || !F.AsciiLetterCode(s[rs] as int) || !U.StartsWithAt(s, "#", re) then Miss
        else
          var d := U.DigitRunEnd(s, re + 1);
          if d == re + 1 || !EndsWord(s, d) then Miss
          else Hit(true, d, if hasOwner then s[q..r1] else "", s[rs..re], s[re + 1..d], "", false)
  }

  // `#<n>\b` after a lead.
  function BareRefAt(s: string, q: nat): Hit
    requires q <= |s|
    ensures BareRefAt(s, q).ok ==> q < BareRefAt(s, q).end <= |s|
  {
    if !LeadsAt(s, q) || !U.StartsWithAt(s, "#", q) then Miss
    else
      var d := U.DigitRunEnd(s, q + 1);
      if d == q + 1 || !EndsWord(s, d) then Miss else Hit(true, d, "", "", s[q + 1..d], "", false)
  }

  // `\bBC\d{6,}\b`.
  function BcRefAt(s: string, i: nat): Hit
    requires i <= |s|
    ensures BcRefAt(s, i).ok ==> i < BcRefAt(s, i).end <= |s|
  {
    if (i > 0 && F.WordCode(s[i - 1] as int)) || !U.StartsWithAt(s, "BC", i) then Miss
    else
      var d := U.DigitRunEnd(s, i + 2);
      if d - (i + 2) < 6 || !EndsWord(s, d) then Miss else Hit(true, d, "", "", s[i + 2..d], "", false)
  }

  // ---------------------------------------------------------------- references in a text

  datatype Ref = Ref(id: string, closes: bool, project: string)
  datatype RefContext = RefContext(hasRepo: bool, owner: string, repo: string, org: string)

  // A GitHub item's `ref`, `^([\w.-]+)/([\w.-]+)#\d+$`, names the repo bare `#<n>` means.
  function ContextOf(isGithub: bool, ref: string, org: string): RefContext
  {
    var none := RefContext(false, "", "", org);
    if !isGithub then none
    else
      var o := RepoRunEnd(ref, 0);
      if o == 0 || !U.StartsWithAt(ref, "/", o) then none
      else
        var r := RepoRunEnd(ref, o + 1);
        if r == o + 1 || !U.StartsWithAt(ref, "#", r) then none
        else
          var d := U.DigitRunEnd(ref, r + 1);
          if d == r + 1 || d != |ref| then none else RefContext(true, ref[..o], ref[o + 1..r], org)
  }

  function RefIndex(refs: seq<Ref>, id: string, i: nat): int
    requires i <= |refs|
    ensures RefIndex(refs, id, i) == -1 || i <= RefIndex(refs, id, i) < |refs|
    ensures RefIndex(refs, id, i) >= 0 ==> refs[RefIndex(refs, id, i)].id == id
    ensures RefIndex(refs, id, i) == -1 ==> forall k :: i <= k < |refs| ==> refs[k].id != id
  {
    var j := ListEnd(refs, i, (r: Ref) => r.id != id);
    if j < |refs| then j else -1
  }

  // A new target goes last; a known one keeps its place, `closes` wins, a project once known stays.
  function AddRef(refs: seq<Ref>, id: string, closes: bool, project: string): seq<Ref>
  {
    var k := RefIndex(refs, id, 0);
    if k < 0 then refs + [Ref(id, closes, project)]
    else
      refs[..k] + [Ref(refs[k].id, refs[k].closes || closes, if project != "" then project else refs[k].project)] + refs[k + 1..]
  }

  function ScanGithubUrls(s: string, i: nat, ctx: RefContext, refs: seq<Ref>): seq<Ref>
    requires i <= |s|
    decreases |s| - i
  {
    if i >= |s| then refs
    else
      var h := GithubUrlAt(s, i);
      if !h.ok then ScanGithubUrls(s, i + 1, ctx, refs)
      else ScanGithubUrls(s, h.end, ctx, AddRef(refs, GithubId(h.owner, h.repo, h.num, ctx.org), ClosesBefore(s, i), ""))
  }

  // `GH#<n>` is the item's own repo, like a bare `#<n>`; "" when there is none.
  function IssueRefId(h: Hit, ctx: RefContext): string
  {
    if h.owner == "" && U.LowerAscii(h.repo) == "gh" then
      (if ctx.hasRepo then NumberedId(ctx.owner, ctx.repo, h.num, ctx.org) else "")
    else NumberedId(if h.owner == "" then ctx.org else h.owner, h.repo, h.num, ctx.org)
  }

  function ScanIssueRefs(s: string, i: nat, ctx: RefContext, refs: seq<Ref>): seq<Ref>
    requires i <= |s|
    decreases |s| - i
  {
    if i >= |s| then refs
    else
      var h := IssueRefAt(s, i);
      if !h.ok then ScanIssueRefs(s, i + 1, ctx, refs)
      else
        var id := IssueRefId(h, ctx);
        ScanIssueRefs(s, h.end, ctx, if id == "" then refs else AddRef(refs, id, ClosesBefore(s, i), ""))
  }

  // The first GitHub reference so far whose number is num.
  function KnownIssueId(refs: seq<Ref>, num: string, i: nat): string
    decreases |refs| - i
  {
    if i >= |refs| then ""
    else
      var id := refs[i].id;
      var tail := "-" + num;
      if U.StartsWithAt(id, "gh-", 0) && |id| >= |tail| && id[|id| - |tail|..] == tail then id
      else KnownIssueId(refs, num, i + 1)
  }

  function BareRefId(refs: seq<Ref>, num: string, ctx: RefContext): string
  {
    var known := KnownIssueId(refs, num, 0);
    if known != "" then known else if ctx.hasRepo then NumberedId(ctx.owner, ctx.repo, num, ctx.org) else ""
  }

  function ScanBareRefs(s: string, i: nat, ctx: RefContext, refs: seq<Ref>): seq<Ref>
    requires i <= |s|
    decreases |s| - i
  {
    if i >= |s| then refs
    else
      var h := BareRefAt(s, i);
      if !h.ok then ScanBareRefs(s, i + 1, ctx, refs)
      else
        var id := BareRefId(refs, h.num, ctx);
        ScanBareRefs(s, h.end, ctx, if id == "" then refs else AddRef(refs, id, ClosesBefore(s, i), ""))
  }

  function ScanBasecampUrls(s: string, i: nat, refs: seq<Ref>): seq<Ref>
    requires i <= |s|
    decreases |s| - i
  {
    if i >= |s| then refs
    else
      var h := BasecampUrlAt(s, i);
      if !h.ok then ScanBasecampUrls(s, i + 1, refs)
      else ScanBasecampUrls(s, h.end, AddRef(refs, BasecampId(h.isMessage, h.num), ClosesBefore(s, i), h.project))
  }

  function ScanBcRefs(s: string, i: nat, refs: seq<Ref>): seq<Ref>
    requires i <= |s|
    decreases |s| - i
  {
    if i >= |s| then refs
    else
      var h := BcRefAt(s, i);
      if !h.ok then ScanBcRefs(s, i + 1, refs)
      else ScanBcRefs(s, h.end, AddRef(refs, BasecampId(false, h.num), ClosesBefore(s, i), ""))
  }

  // Every reference in a text, in the scripts' order: GitHub links, `repo#n`, bare `#n`,
  // Basecamp links, `BC<n>`; each pattern scans left to right, resuming after each match.
  function ExtractRefs(s: string, ctx: RefContext): seq<Ref>
  {
    ScanBcRefs(s, 0, ScanBasecampUrls(s, 0, ScanBareRefs(s, 0, ctx, ScanIssueRefs(s, 0, ctx, ScanGithubUrls(s, 0, ctx, [])))))
  }

  // A reference's key. Each target once is augur-formal's Lists.KeysDistinct over it.
  function RefId(r: Ref): string { r.id }

  lemma AddRefDistinct(refs: seq<Ref>, id: string, closes: bool, project: string)
    requires L.KeysDistinct(refs, RefId)
    ensures L.KeysDistinct(AddRef(refs, id, closes, project), RefId)
  {
  }

  // A closing reference stays closing: a later mention never downgrades it.
  lemma AddRefKeepsCloses(refs: seq<Ref>, id: string, closes: bool, project: string, k: nat)
    requires k < |refs| && refs[k].closes
    ensures var out := AddRef(refs, id, closes, project); exists j :: 0 <= j < |out| && out[j].id == refs[k].id && out[j].closes
  {
    var out := AddRef(refs, id, closes, project);
    assert out[k].id == refs[k].id && out[k].closes;
  }

  lemma ScanGithubUrlsDistinct(s: string, i: nat, ctx: RefContext, refs: seq<Ref>)
    requires i <= |s| && L.KeysDistinct(refs, RefId)
    ensures L.KeysDistinct(ScanGithubUrls(s, i, ctx, refs), RefId)
    decreases |s| - i
  {
    if i < |s| {
      var h := GithubUrlAt(s, i);
      if !h.ok { ScanGithubUrlsDistinct(s, i + 1, ctx, refs); }
      else {
        var id := GithubId(h.owner, h.repo, h.num, ctx.org);
        AddRefDistinct(refs, id, ClosesBefore(s, i), "");
        ScanGithubUrlsDistinct(s, h.end, ctx, AddRef(refs, id, ClosesBefore(s, i), ""));
      }
    }
  }

  lemma ScanIssueRefsDistinct(s: string, i: nat, ctx: RefContext, refs: seq<Ref>)
    requires i <= |s| && L.KeysDistinct(refs, RefId)
    ensures L.KeysDistinct(ScanIssueRefs(s, i, ctx, refs), RefId)
    decreases |s| - i
  {
    if i < |s| {
      var h := IssueRefAt(s, i);
      if !h.ok { ScanIssueRefsDistinct(s, i + 1, ctx, refs); }
      else {
        var id := IssueRefId(h, ctx);
        if id != "" { AddRefDistinct(refs, id, ClosesBefore(s, i), ""); }
        ScanIssueRefsDistinct(s, h.end, ctx, if id == "" then refs else AddRef(refs, id, ClosesBefore(s, i), ""));
      }
    }
  }

  lemma ScanBareRefsDistinct(s: string, i: nat, ctx: RefContext, refs: seq<Ref>)
    requires i <= |s| && L.KeysDistinct(refs, RefId)
    ensures L.KeysDistinct(ScanBareRefs(s, i, ctx, refs), RefId)
    decreases |s| - i
  {
    if i < |s| {
      var h := BareRefAt(s, i);
      if !h.ok { ScanBareRefsDistinct(s, i + 1, ctx, refs); }
      else {
        var id := BareRefId(refs, h.num, ctx);
        if id != "" { AddRefDistinct(refs, id, ClosesBefore(s, i), ""); }
        ScanBareRefsDistinct(s, h.end, ctx, if id == "" then refs else AddRef(refs, id, ClosesBefore(s, i), ""));
      }
    }
  }

  lemma ScanBasecampUrlsDistinct(s: string, i: nat, refs: seq<Ref>)
    requires i <= |s| && L.KeysDistinct(refs, RefId)
    ensures L.KeysDistinct(ScanBasecampUrls(s, i, refs), RefId)
    decreases |s| - i
  {
    if i < |s| {
      var h := BasecampUrlAt(s, i);
      if !h.ok { ScanBasecampUrlsDistinct(s, i + 1, refs); }
      else {
        var id := BasecampId(h.isMessage, h.num);
        AddRefDistinct(refs, id, ClosesBefore(s, i), h.project);
        ScanBasecampUrlsDistinct(s, h.end, AddRef(refs, id, ClosesBefore(s, i), h.project));
      }
    }
  }

  lemma ScanBcRefsDistinct(s: string, i: nat, refs: seq<Ref>)
    requires i <= |s| && L.KeysDistinct(refs, RefId)
    ensures L.KeysDistinct(ScanBcRefs(s, i, refs), RefId)
    decreases |s| - i
  {
    if i < |s| {
      var h := BcRefAt(s, i);
      if !h.ok { ScanBcRefsDistinct(s, i + 1, refs); }
      else {
        var id := BasecampId(false, h.num);
        AddRefDistinct(refs, id, ClosesBefore(s, i), "");
        ScanBcRefsDistinct(s, h.end, AddRef(refs, id, ClosesBefore(s, i), ""));
      }
    }
  }

  // The references of a text name each target once.
  lemma ExtractRefsDistinct(s: string, ctx: RefContext)
    ensures L.KeysDistinct(ExtractRefs(s, ctx), RefId)
  {
    ScanGithubUrlsDistinct(s, 0, ctx, []);
    var a := ScanGithubUrls(s, 0, ctx, []);
    ScanIssueRefsDistinct(s, 0, ctx, a);
    var b := ScanIssueRefs(s, 0, ctx, a);
    ScanBareRefsDistinct(s, 0, ctx, b);
    var c := ScanBareRefs(s, 0, ctx, b);
    ScanBasecampUrlsDistinct(s, 0, c);
    ScanBcRefsDistinct(s, 0, ScanBasecampUrls(s, 0, c));
  }

  // ---------------------------------------------------------------- comment headings
  // `^### (.+?) · (\S+)\s*$`, multiline. The author is the shortest run with no line end that
  // ` · <when>` follows; `\s*` is greedy, so the heading ends at the last line end in the
  // whitespace after `<when>`, or at the end of the text.

  datatype Head = Head(ok: bool, end: nat, author: string, at: string)

  const NoHead: Head := Head(false, 0, "", "")

  function LastLineEnd(s: string, lo: nat, hi: nat): int
    requires lo <= hi <= |s|
    ensures LastLineEnd(s, lo, hi) == -1 || lo <= LastLineEnd(s, lo, hi) < hi
  {
    var j := RunStart(s, lo, hi, SI.NotLineTerminatorCode);
    if j > lo then j - 1 else -1
  }

  function HeadTailEnd(s: string, t: nat): int
    requires t <= |s|
    ensures HeadTailEnd(s, t) == -1 || t < HeadTailEnd(s, t) <= |s|
  {
    var e := U.WordEnd(s, t);
    if e == t then -1
    else
      var w := U.SpaceRunEnd(s, e);
      if w == |s| then w else LastLineEnd(s, e, w)
  }

  function HeadFrom(s: string, a: nat, m: nat): Head
    requires a < m <= |s|
    ensures HeadFrom(s, a, m).ok ==> m < HeadFrom(s, a, m).end <= |s|
    decreases |s| - m
  {
    var end := if U.StartsWithAt(s, " \u00b7 ", m) then HeadTailEnd(s, m + 3) else -1;
    if end >= 0 then Head(true, end, s[a..m], s[m + 3..U.WordEnd(s, m + 3)])
    else if m >= |s| || F.LineTerminatorCode(s[m] as int) then NoHead
    else HeadFrom(s, a, m + 1)
  }

  function HeadAt(s: string, p: nat): Head
    requires p <= |s|
    ensures HeadAt(s, p).ok ==> p < HeadAt(s, p).end <= |s|
  {
    if p > 0 && !F.LineTerminatorCode(s[p - 1] as int) then NoHead
    else if !U.StartsWithAt(s, "### ", p) then NoHead
    else
      var a := p + 4;
      if a >= |s| || F.LineTerminatorCode(s[a] as int) then NoHead else HeadFrom(s, a, a + 1)
  }

  datatype Segment = Segment(author: string, at: string, text: string)

  function NextHead(s: string, i: nat): nat
    requires i <= |s|
    ensures i <= NextHead(s, i) <= |s|
    decreases |s| - i
  {
    if i >= |s| then |s| else if HeadAt(s, i).ok then i else NextHead(s, i + 1)
  }

  function CommentsFrom(s: string, p: nat): seq<Segment>
    requires p <= |s|
    decreases |s| - p
  {
    if p >= |s| then []
    else
      var h := HeadAt(s, p);
      if !h.ok then []
      else
        var q := NextHead(s, h.end);
        [Segment(h.author, h.at, s[h.end..q])] + CommentsFrom(s, q)
  }

  // An item's body: the description, then one segment per comment heading.
  function SplitSegments(body: string, author: string, at: string): seq<Segment>
  {
    var first := NextHead(body, 0);
    [Segment(author, at, body[..first])] + CommentsFrom(body, first)
  }

  // ---------------------------------------------------------------- frontmatter YAML


  predicate Mark(c: int) { c == 58 || c == 35 || c == 44 || c == 91 || c == 93 || c == 34 || c == 39 }

  predicate HasMark(s: string)
  {
    exists k :: 0 <= k < |s| && Mark(s[k] as int)
  }

  predicate HasDoubleQuote(s: string)
  {
    exists k :: 0 <= k < |s| && s[k] == '"'
  }

  // A value is written plain unless it is empty, holds a mark, or starts or ends with whitespace;
  // then quoted, single quotes when it holds a double quote.
  predicate IsPlain(t: string)
  {
    |t| > 0 && !HasMark(t) && !F.JsSpaceCode(t[0] as int) && !F.JsSpaceCode(t[|t| - 1] as int)
  }

  function FormatScalar(t: string): string
  {
    if IsPlain(t) then t else if HasDoubleQuote(t) then "'" + t + "'" else "\"" + t + "\""
  }

  function FormatItems(items: seq<string>, i: nat): string
    decreases |items| - i
  {
    if i >= |items| then ""
    else if i + 1 >= |items| then FormatScalar(items[i])
    else FormatScalar(items[i]) + ", " + FormatItems(items, i + 1)
  }

  function FormatList(items: seq<string>): string
  {
    "[" + FormatItems(items, 0) + "]"
  }

  // Trimmed, and unquoted when it is `"..."` or `'...'` with no line end inside.
  function ParseScalar(raw: string): string
  {
    var v := U.Trim(raw);
    if |v| < 2 then v
    else if (v[0] != '"' && v[0] != '\'') || v[|v| - 1] != v[0] then v
    else if NoLineEnd(v[1..|v| - 1]) then v[1..|v| - 1]
    else v
  }

  function CommaFrom(s: string, i: nat): nat
    requires i <= |s|
    ensures i <= CommaFrom(s, i) <= |s|
  {
    ScanEnd(s, i, (c: int) => c != 44)
  }

  function SplitItems(s: string, i: nat): seq<string>
    requires i <= |s|
    decreases |s| - i
  {
    var c := CommaFrom(s, i);
    if c >= |s| then [ParseScalar(s[i..c])] else [ParseScalar(s[i..c])] + SplitItems(s, c + 1)
  }

  datatype YamlValue = YamlValue(isList: bool, scalar: string, items: seq<string>)

  function ParseValue(raw: string): YamlValue
  {
    var v := U.Trim(raw);
    if |v| < 2 || v[0] != '[' || v[|v| - 1] != ']' then YamlValue(false, ParseScalar(v), [])
    else
      var inner := U.Trim(v[1..|v| - 1]);
      if |inner| == 0 then YamlValue(true, "", []) else YamlValue(true, "", SplitItems(inner, 0))
  }

  // String.prototype.trim is augur-formal's Utils.Trim. It leaves a text with no whitespace at
  // either end as it is, and drops a single leading space.
  lemma TrimSolid(t: string)
    requires |t| > 0 && !F.JsSpaceCode(t[0] as int) && !F.JsSpaceCode(t[|t| - 1] as int)
    ensures U.Trim(t) == t
  {
    FF.TrimIs(t, 0, |t|);
    assert t[0..|t|] == t;
  }

  lemma TrimLeadingSpace(t: string)
    requires |t| > 0 && !F.JsSpaceCode(t[0] as int) && !F.JsSpaceCode(t[|t| - 1] as int)
    ensures U.Trim(" " + t) == t
  {
    var u := " " + t;
    assert u[0] == ' ' && u[1] == t[0] && u[|u| - 1] == t[|t| - 1];
    FF.TrimIs(u, 1, |u|);
    assert u[1..|u|] == t;
  }

  lemma FormattedIsSolid(t: string)
    ensures |FormatScalar(t)| > 0
    ensures !F.JsSpaceCode(FormatScalar(t)[0] as int) && !F.JsSpaceCode(FormatScalar(t)[|FormatScalar(t)| - 1] as int)
  {
  }

  // A value written by FormatScalar reads back as it was, when it has no line end.
  lemma ScalarRoundTrip(t: string)
    requires NoLineEnd(t)
    ensures ParseScalar(FormatScalar(t)) == t
  {
    var f := FormatScalar(t);
    FormattedIsSolid(t);
    TrimSolid(f);
    if IsPlain(t) {
      assert t[0] != '"' && t[0] != '\'' by { assert !Mark(t[0] as int); }
    } else {
      assert f[1..|f| - 1] == t;
    }
  }

  // After `key:`, a written scalar reads back: the space after the colon is trimmed, and a plain
  // value never looks like a list.
  lemma ValueRoundTrip(t: string)
    requires NoLineEnd(t)
    ensures ParseValue(" " + FormatScalar(t)) == YamlValue(false, t, [])
  {
    var f := FormatScalar(t);
    FormattedIsSolid(t);
    TrimLeadingSpace(f);
    TrimSolid(f);
    ScalarRoundTrip(t);
    if IsPlain(t) { assert f[0] != '[' by { assert !Mark(f[0] as int); } }
  }

  // ---------------------------------------------------------------- frontmatter lines

  datatype LineKind = Blank | Item | Pair | Bad
  datatype YamlLine = YamlLine(kind: LineKind, key: string, rest: string)

  predicate KeyChar(c: int) { 97 <= c <= 122 || c == 95 }

  function KeyRunEnd(s: string, i: nat): nat
    requires i <= |s|
    ensures i <= KeyRunEnd(s, i) <= |s|
  {
    ScanEnd(s, i, KeyChar)
  }

  // `^\s+-\s+(.+)$`: the greedy `\s+` leaves the rest as the text; when that is empty, `.+`
  // takes the last whitespace, if it is not a line end.
  function ItemStart(line: string): int
    ensures ItemStart(line) == -1 || 0 <= ItemStart(line) < |line|
  {
    var i := U.SpaceRunEnd(line, 0);
    if i == 0 || !U.StartsWithAt(line, "-", i) then -1
    else
      var j := U.SpaceRunEnd(line, i + 1);
      if j == i + 1 then -1
      else if j < |line| then (if NoLineEnd(line[j..]) then j else -1)
      else if j - 1 >= i + 2 && !F.LineTerminatorCode(line[j - 1] as int) then j - 1
      else -1
  }

  // `^\s*(#.*)?$` is blank or a comment; then an item; then `^([a-z_]+):(.*)$`.
  function ClassifyLine(line: string): YamlLine
  {
    var s := U.SpaceRunEnd(line, 0);
    if s == |line| || (U.StartsWithAt(line, "#", s) && NoLineEnd(line[s + 1..])) then YamlLine(Blank, "", "")
    else
      var t := ItemStart(line);
      if t >= 0 then YamlLine(Item, "", line[t..])
      else
        var k := KeyRunEnd(line, 0);
        if k > 0 && U.StartsWithAt(line, ":", k) && NoLineEnd(line[k + 1..]) then YamlLine(Pair, line[..k], line[k + 1..])
        else YamlLine(Bad, "", "")
  }

  datatype YamlEntry = YamlEntry(key: string, value: YamlValue)
  datatype YamlProblem = YamlProblem(line: nat, kind: string, text: string)
  datatype Yaml = Yaml(entries: seq<YamlEntry>, problems: seq<YamlProblem>)

  function EntryIndex(entries: seq<YamlEntry>, key: string, i: nat): int
    requires i <= |entries|
    ensures EntryIndex(entries, key, i) == -1 || i <= EntryIndex(entries, key, i) < |entries|
  {
    var j := ListEnd(entries, i, (e: YamlEntry) => e.key != key);
    if j < |entries| then j else -1
  }

  // Setting a key: a new key goes last; a key seen before keeps its place with the new value (a
  // JavaScript object's order). That is one step of augur-formal's Lists.KeepEachKey by EntryKey.
  function EntryKey(e: YamlEntry): string { e.key }

  // An `- item` line adds to the list being read: the entry whose key is listKey (keys are unique).
  function PushItemFrom(entries: seq<YamlEntry>, i: nat, listKey: string, item: string): seq<YamlEntry>
    decreases |entries| - i
  {
    if i >= |entries| then []
    else
      var e := entries[i];
      [if e.key == listKey then YamlEntry(e.key, YamlValue(true, "", e.value.items + [item])) else e] +
      PushItemFrom(entries, i + 1, listKey, item)
  }

  function PushItem(entries: seq<YamlEntry>, listKey: string, item: string): seq<YamlEntry>
  {
    PushItemFrom(entries, 0, listKey, item)
  }

  function ReadPair(yaml: Yaml, i: nat, key: string, rest: string): Yaml
  {
    var value := if |U.Trim(rest)| == 0 then YamlValue(true, "", []) else ParseValue(rest);
    var problems := if EntryIndex(yaml.entries, key, 0) >= 0 then yaml.problems + [YamlProblem(i, "duplicate", key)] else yaml.problems;
    Yaml(L.KeepEachKey(yaml.entries, [YamlEntry(key, value)], EntryKey, 0), problems)
  }

  // Lines in order; a `key:` with nothing after it opens a list its `- item` lines fill.
  function ReadLines(lines: seq<string>, i: nat, listKey: string, yaml: Yaml): Yaml
    decreases |lines| - i
  {
    if i >= |lines| then yaml
    else
      var line := ClassifyLine(lines[i]);
      if line.kind == Blank then ReadLines(lines, i + 1, listKey, yaml)
      else if line.kind == Item && listKey != "" then
        ReadLines(lines, i + 1, listKey, Yaml(PushItem(yaml.entries, listKey, ParseScalar(line.rest)), yaml.problems))
      else if line.kind == Pair then
        ReadLines(lines, i + 1, if |U.Trim(line.rest)| == 0 then line.key else "", ReadPair(yaml, i, line.key, line.rest))
      else
        ReadLines(lines, i + 1, listKey, Yaml(yaml.entries, yaml.problems + [YamlProblem(i, "bad", U.Trim(lines[i]))]))
  }

  function ParseYaml(lines: seq<string>): Yaml
  {
    ReadLines(lines, 0, "", Yaml([], []))
  }

  // ---------------------------------------------------------------- field formats

  predicate IdStart(c: int) { 97 <= c <= 122 || 48 <= c <= 57 }
  predicate IdChar(c: int) { IdStart(c) || c == 46 || c == 95 || c == 45 }

  // `^[a-z0-9][a-z0-9._-]*$`
  predicate IsId(s: string)
  {
    |s| > 0 && IdStart(s[0] as int) && forall k :: 1 <= k < |s| ==> IdChar(s[k] as int)
  }

  // `\d{n}` at i is augur-formal's Timestamps.DigitsAt.

  predicate DayPart(s: string)
  {
    TS.DigitsAt(s, 0, 4) && U.StartsWithAt(s, "-", 4) && TS.DigitsAt(s, 5, 2) && U.StartsWithAt(s, "-", 7) && TS.DigitsAt(s, 8, 2)
  }

  function AfterSeconds(s: string, p: nat): nat
    requires p <= |s|
    ensures p <= AfterSeconds(s, p) <= |s|
  {
    if !U.StartsWithAt(s, ":", p) || !TS.DigitsAt(s, p + 1, 2) then p
    else if !U.StartsWithAt(s, ".", p + 3) then p + 3
    else if U.DigitRunEnd(s, p + 4) > p + 4 then U.DigitRunEnd(s, p + 4) else p + 3
  }

  function AfterZone(s: string, p: nat): int
  {
    if U.StartsWithAt(s, "Z", p) then p + 1
    else if !U.StartsWithAt(s, "+", p) && !U.StartsWithAt(s, "-", p) then p
    else if !TS.DigitsAt(s, p + 1, 2) then -1
    else
      var c := if U.StartsWithAt(s, ":", p + 3) then p + 4 else p + 3;
      if TS.DigitsAt(s, c, 2) then c + 2 else -1
  }

  // `^\d{4}-\d{2}-\d{2}(T\d{2}:\d{2}(:\d{2}(\.\d+)?)?(Z|[+-]\d{2}:?\d{2})?)?$`
  predicate IsWhen(s: string)
  {
    DayPart(s) &&
    (|s| == 10 ||
     (U.StartsWithAt(s, "T", 10) && TS.DigitsAt(s, 11, 2) && U.StartsWithAt(s, ":", 13) && TS.DigitsAt(s, 14, 2) &&
      AfterZone(s, AfterSeconds(s, 16)) == |s|))
  }

  // `^\d{4}-\d{2}-\d{2} \d{2}:\d{2}$`
  predicate IsStamp(s: string)
  {
    |s| == 16 && DayPart(s) && U.StartsWithAt(s, " ", 10) && TS.DigitsAt(s, 11, 2) && U.StartsWithAt(s, ":", 13) && TS.DigitsAt(s, 14, 2)
  }

  function EqualsCount(s: string): nat
  {
    if |s| == 0 then 0 else (if s[0] == '=' then 1 else 0) + EqualsCount(s[1..])
  }

  function FirstEquals(s: string, i: nat): nat
    requires i <= |s|
    ensures i <= FirstEquals(s, i) <= |s|
  {
    ScanEnd(s, i, (c: int) => c != 61)
  }

  // `^[^=]+=[^=]+$`: exactly one `=`, with text before it and after it.
  predicate IsAlias(s: string)
  {
    EqualsCount(s) == 1 && FirstEquals(s, 0) > 0 && FirstEquals(s, 0) + 1 < |s|
  }

  // `^[\w.-]+(\/[\w.-]+)?$`
  predicate IsWatchRepo(s: string)
  {
    var a := RepoRunEnd(s, 0);
    a > 0 && (a == |s| || (U.StartsWithAt(s, "/", a) && RepoRunEnd(s, a + 1) > a + 1 && RepoRunEnd(s, a + 1) == |s|))
  }

  // `^([1-9]|[1-5]\d|60)$`
  predicate IsMinutes(s: string)
  {
    (|s| == 1 && '1' <= s[0] <= '9') || (|s| == 2 && (('1' <= s[0] <= '5' && F.DigitCode(s[1] as int)) || s == "60"))
  }

  lemma MinutesAreOneToSixty()
    ensures IsMinutes("1") && IsMinutes("59") && IsMinutes("60")
    ensures !IsMinutes("0") && !IsMinutes("61") && !IsMinutes("05") && !IsMinutes("")
  {
  }

  predicate MatchesFormat(format: string, v: string)
  {
    if format == "id" then IsId(v)
    else if format == "text" then exists k :: 0 <= k < |v| && !F.JsSpaceCode(v[k] as int)
    else if format == "alias" then IsAlias(v)
    else if format == "watch-repo" then IsWatchRepo(v)
    else if format == "repo" then |v| > 0 && RepoRunEnd(v, 0) == |v|
    else if format == "digits" then |v| > 0 && D.AllDigits(v)
    else if format == "minutes" then IsMinutes(v)
    else if format == "url" then U.StartsWithAt(v, "http://", 0) || U.StartsWithAt(v, "https://", 0)
    else if format == "when" then IsWhen(v)
    else if format == "stamp" then IsStamp(v)
    else false
  }

  // The first problem with a scalar field: missing or empty, outside its enum, then its format.
  function ScalarProblem(isList: bool, v: string, hasEnum: bool, allowed: seq<string>, format: string): string
  {
    if isList || |v| == 0 then "empty"
    else if hasEnum && v !in allowed then "enum"
    else if format != "" && !MatchesFormat(format, v) then "format"
    else ""
  }

  function IdFromFile(name: string, folder: string): string
  {
    if name == "README" then folder else name
  }

  // ---------------------------------------------------------------- order

  // JavaScript's string order (code units, a prefix first) is augur-formal's Utils.CompareFrom
  // from 0.

  // ---------------------------------------------------------------- refresh, briefs, digest

  // Durations and expiry are augur-formal's Durations and Foundation.Live.
  const StaleLockMs: int := Du.ToMillis(Du.Minutes(15)).ms
  predicate IsLockStale(now: int, lockedAt: int) { !F.Live(lockedAt + StaleLockMs, now) }

  // Ages are told from moments (milliseconds after 1970-01-01T00:00:00Z, -1 when the text is no
  // time, WorkLog.WhenMs), never from a time's text: a time with no offset is UTC, so a report
  // minutes old never reads as hours old on a machine west of UTC (the owner, 2026-12-17). A
  // moment not known is never quiet, due soon or stale.
  const DayMs: int := Du.ToMillis(Du.Days(1)).ms
  const QuietMs: int := 14 * DayMs

  predicate IsQuiet(updatedMs: int, todayMs: int) { updatedMs >= 0 && todayMs >= 0 && todayMs - updatedMs >= QuietMs }

  predicate IsOverdue(due: string, today: string) { due != "" && U.CompareFrom(due, today, 0) < 0 }

  // Due today or within 7 days: before the start of the eighth day after today.
  predicate IsDueSoon(due: string, today: string, dueMs: int, todayMs: int)
  {
    due != "" && U.CompareFrom(due, today, 0) >= 0 && dueMs >= 0 && todayMs >= 0 && dueMs - todayMs < 8 * DayMs
  }

  // No activity for 30 days or more.
  predicate IsStale(touchedMs: int, todayMs: int) { touchedMs >= 0 && todayMs >= 0 && todayMs - touchedMs >= 30 * DayMs }

  // An item cannot be both overdue and due soon.
  lemma OverdueIsNotDueSoon(due: string, today: string, dueMs: int, todayMs: int)
    ensures !(IsOverdue(due, today) && IsDueSoon(due, today, dueMs, todayMs))
  {
  }

  // The old day count, `Math.floor((to - from) / DAY)`, gave the same answers: 7 days or fewer is
  // before 8 whole days, and 30 or more is 30 whole days.
  lemma DayCountsAgree(fromMs: int, toMs: int)
    ensures (toMs - fromMs) / DayMs <= 7 <==> toMs - fromMs < 8 * DayMs
    ensures (toMs - fromMs) / DayMs >= 30 <==> toMs - fromMs >= 30 * DayMs
  {
  }

  predicate IsBotName(p: string) { U.EndsWith(p, "[bot]") }
  predicate WaitsOn(hasAuthor: bool, isMe: bool, isBot: bool) { hasAuthor && !isMe && !isBot }
  predicate HoldsUp(owners: int, anyIsMe: bool) { owners > 0 && !anyIsMe }
  predicate IsListed(isBasecamp: bool, isAssigned: bool, isIssue: bool, watched: bool)
  {
    if isBasecamp then isAssigned else isIssue && watched
  }

  function RowsLeftOut(total: int): int { if total > 15 then total - 15 else 0 }

  // ---------------------------------------------------------------- the chart


  function NodeName(s: string): string
    ensures |NodeName(s)| == |s|
  {
    if |s| == 0 then "" else (if F.AlnumCode(s[0] as int) then [s[0]] else "_") + NodeName(s[1..])
  }

  function NodeId(id: string): string
  {
    "n_" + NodeName(id)
  }

  // A node id is a Mermaid-safe word: letters, digits and underscores only.
  lemma NodeNameIsSafe(s: string)
    ensures forall k :: 0 <= k < |NodeName(s)| ==> F.AlnumCode(NodeName(s)[k] as int) || NodeName(s)[k] == '_'
  {
    if |s| > 0 {
      NodeNameIsSafe(s[1..]);
      var head := if F.AlnumCode(s[0] as int) then [s[0]] else "_";
      assert NodeName(s) == head + NodeName(s[1..]);
    }
  }

  datatype Edge = Edge(from: string, to: string, closes: bool)

  function EdgeIndex(edges: seq<Edge>, from: string, to: string, i: nat): int
    requires i <= |edges|
    ensures EdgeIndex(edges, from, to, i) == -1 || i <= EdgeIndex(edges, from, to, i) < |edges|
    ensures EdgeIndex(edges, from, to, i) >= 0 ==> edges[EdgeIndex(edges, from, to, i)].from == from && edges[EdgeIndex(edges, from, to, i)].to == to
    ensures EdgeIndex(edges, from, to, i) == -1 ==> forall k :: i <= k < |edges| ==> !(edges[k].from == from && edges[k].to == to)
  {
    var j := ListEnd(edges, i, (e: Edge) => !(e.from == from && e.to == to));
    if j < |edges| then j else -1
  }

  // One edge per pair, in the order first seen; `closes` wins.
  function AddEdge(edges: seq<Edge>, from: string, to: string, closes: bool): seq<Edge>
  {
    var k := EdgeIndex(edges, from, to, 0);
    if k < 0 then edges + [Edge(from, to, closes)]
    else edges[..k] + [Edge(edges[k].from, edges[k].to, edges[k].closes || closes)] + edges[k + 1..]
  }

  // An edge's key. Each pair once is augur-formal's Lists.KeysDistinct over it.
  function EdgeKey(e: Edge): (string, string) { (e.from, e.to) }

  lemma AddEdgeDistinct(edges: seq<Edge>, from: string, to: string, closes: bool)
    requires L.KeysDistinct(edges, EdgeKey)
    ensures L.KeysDistinct(AddEdge(edges, from, to, closes), EdgeKey)
  {
  }

  // ---------------------------------------------------------------- hub ids from Basecamp

  // A hub id from a Basecamp project's name is augur-formal's TextForms.HyphenSlug: lowered, its
  // letters and digits kept, each run of anything else one hyphen, none at the ends
  // (HyphenSlugIsSlug).

  // ---------------------------------------------------------------- follow

  // A followed reference: listed to fetch, another org's, synced in full already, or pulled.
  function FollowKind(id: string, org: string, owned: bool): string
  {
    if U.StartsWithAt(id, "bc-", 0) then "basecamp"
    else
      var gh := ParseGithubId(id, org);
      if !gh.ok || gh.owner != org then "external" else if owned then "owned" else "pull"
  }

  function TodoProject(linkProject: string, elsewhere: string, hubProjects: seq<string>): string
  {
    if linkProject != "" then linkProject
    else if elsewhere != "" then elsewhere
    else if |hubProjects| == 1 then hubProjects[0]
    else ""
  }

  // A transferred issue answers at its old path: its page is not under `/<org>/<repo>/issues/`.
  predicate MovedAway(htmlUrl: string, org: string, repo: string)
  {
    !U.IncludesFrom(U.LowerAscii(htmlUrl), U.LowerAscii("/" + org + "/" + repo + "/issues/"), 0)
  }

  predicate IsRootItem(isBasecamp: bool, ownedRepo: bool) { isBasecamp || ownedRepo }
  predicate IsPruned(isGithub: bool, isRoot: bool, visited: bool) { isGithub && !isRoot && !visited }
  predicate IsHubFor(hubId: string, followed: seq<string>, repo: string) { hubId == repo || repo in followed }

  // A followed issue, read again: one that could not be read is a failure and keeps its item; one
  // moved to another repo, or no longer open, drops its item; else it is kept and written.
  datatype FollowStep = FollowFailed | FollowMoved | FollowClosed | FollowKept

  function FollowStepOf(found: bool, moved: bool, open: bool): FollowStep
  {
    if !found then FollowFailed else if moved then FollowMoved else if !open then FollowClosed
    else FollowKept
  }

  // An item is dropped only for an issue that was read: a failed read never deletes.
  lemma FollowDropsOnlyWhatWasRead(found: bool, moved: bool, open: bool)
    ensures FollowStepOf(found, moved, open) in {FollowMoved, FollowClosed} <==> found && (moved || !open)
  {
  }

  // ---------------------------------------------------------------- Basecamp import
  // work/ holds open work only. A closed todo removes its item, when there is one, and is never
  // written; an open todo whose item is filed under another hub is moved (the old file removed,
  // the new written); any other open todo is written in place.
  datatype ImportStep = ImportSkip | ImportRemove | ImportMove | ImportWrite

  function ImportStepOf(closed: bool, hasPrior: bool, priorIsTarget: bool): ImportStep
  {
    if closed then (if hasPrior then ImportRemove else ImportSkip)
    else if hasPrior && !priorIsTarget then ImportMove
    else ImportWrite
  }

  // A file is removed only for a closed todo that has one, or to move an open one; a closed todo
  // is never written.
  lemma ImportStepSafe(closed: bool, hasPrior: bool, priorIsTarget: bool)
    ensures ImportStepOf(closed, hasPrior, priorIsTarget) == ImportRemove ==> closed && hasPrior
    ensures ImportStepOf(closed, hasPrior, priorIsTarget) == ImportMove ==> !closed && hasPrior && !priorIsTarget
    ensures closed ==> ImportStepOf(closed, hasPrior, priorIsTarget) in {ImportRemove, ImportSkip}
  {
  }

  // ---------------------------------------------------------------- small rules


  function LaterText(a: string, b: string): string { if U.CompareFrom(a, b, 0) < 0 then b else a }

  function EarlierPresent(a: string, b: string): string
  {
    if a == "" then b else if b == "" then a else if U.CompareFrom(b, a, 0) < 0 then b else a
  }

  predicate AutoSyncOf(value: string) { value != "false" }

  // The GitHub org work/README.md names (`org:`), or SimpleApps' when it names none.
  const DefaultOrg: string := "simpleapps-com"

  function OrgOf(value: string): string { FT.NonEmptyOr(value, DefaultOrg) }

  // How often the pane checks: `sync_minutes`, validated as 1 to 60, else 5.
  function SyncMinutesOf(isSet: bool, minutes: int): int { if isSet then minutes else 5 }

  // ---------------------------------------------------------------- numbers in text
  // A text reads as the number n exactly when it is n's decimal text: augur-formal's
  // `Foundation.Decimal`, JavaScript's `String(n)`. So "", " 5", "05", "0x10", "1e1", "-1" and
  // "5.0" read as no number, where JavaScript's `Number()` reads most of them. At most 15 digits,
  // so the value is exact in a JavaScript number (10^15 < 2^53).
  predicate ReadsAs(s: string, n: nat) { |s| <= 15 && F.Decimal(n) == s }

  // A positive whole number as text: a Basecamp project id, or a todo id remembered by number.
  // Ids are always positive (the owner, 2026-12-17), so any other text is no id.
  predicate PositiveIs(s: string, n: nat) { n >= 1 && ReadsAs(s, n) }

  // A Basecamp todo's number: its id is `BasecampId(false, <the decimal of n>)`, and n ≥ 1.
  predicate TodoNumberIs(id: string, n: nat)
  {
    n >= 1 && |id| >= 8 && id[..8] == "bc-todo-" && ReadsAs(id[8..], n)
  }

  // `sync_minutes` as text: a valid `minutes` value (1 to 60) reads as its number; anything else,
  // set or not, is the default, 5.
  predicate MinutesSettingIs(text: string, m: int)
  {
    if IsMinutes(text) then m >= 0 && ReadsAs(text, m) else m == 5
  }

  lemma NumberExamples()
    ensures ReadsAs("12", 12) && ReadsAs("0", 0)
    ensures !ReadsAs("012", 12) && !ReadsAs(" 12", 12) && !ReadsAs("", 0)
    ensures TodoNumberIs("bc-todo-123456789", 123456789)
    ensures MinutesSettingIs("15", 15) && MinutesSettingIs("90", 5) && MinutesSettingIs(" 5", 5)
  {
    assert F.Decimal(12) == F.Decimal(1) + [F.Digit(2)];
    assert F.Decimal(12) == "12";
    assert "bc-todo-123456789"[8..] == "123456789";
    assert F.Decimal(123456789) == "123456789";
    assert F.Decimal(15) == "15";
  }

  function ProjectOfRef(ref: string): string
  {
    if !U.StartsWithAt(ref, "basecamp:", 0) then ""
    else
      var d := U.DigitRunEnd(ref, 9);
      if d > 9 && U.StartsWithAt(ref, "/", d) then ref[9..d] else ""
  }

  predicate IsAutoHub(summary: string) { U.StartsWithAt(summary, "Auto-created by work ", 0) }
  predicate IsVisibleName(name: string) { !U.StartsWithAt(name, ".", 0) }
  predicate IsEmptyHub(others: seq<string>, visibleItems: int)
  {
    (forall k :: 0 <= k < |others| ==> others[k] == "items") && visibleItems == 0
  }

  // The digits of the first `/projects/<n>/` in a URL.
  function ProjectInUrlFrom(url: string, i: nat): string
    requires i <= |url|
    decreases |url| - i
  {
    if i >= |url| then ""
    else if U.StartsWithAt(url, "/projects/", i) && U.DigitRunEnd(url, i + 10) > i + 10 && U.StartsWithAt(url, "/", U.DigitRunEnd(url, i + 10))
    then url[i + 10..U.DigitRunEnd(url, i + 10)]
    else ProjectInUrlFrom(url, i + 1)
  }

  function ProjectInUrl(url: string): string { ProjectInUrlFrom(url, 0) }

  // A Markdown table cell (briefs, the digest, the list) is augur-formal's TextForms.TableCell:
  // `|` escaped, each run of whitespace one space, proved to stay in its row (TableCellIsOneCell,
  // GH #41).

  predicate MarkersInOrder(start: int, end: int) { start != -1 && end >= start }

  function LastSet(flags: seq<bool>, i: nat): int
    requires i <= |flags|
    ensures -1 <= LastSet(flags, i) < i
    decreases i
  {
    if i == 0 then -1 else if flags[i - 1] then i - 1 else LastSet(flags, i - 1)
  }

  function LastMineIndex(mine: seq<bool>): int { LastSet(mine, |mine|) }

  predicate IsUnfetched(id: string, known: bool) { U.StartsWithAt(id, "bc-", 0) && !known }
  predicate IsMine(ownedRepo: bool, anyIsMe: bool) { ownedRepo || anyIsMe }

  function ImpactOrder(blockedA: int, blockedB: int, dependentsA: int, dependentsB: int, sinceA: string, sinceB: string): int
  {
    if blockedA != blockedB then blockedB - blockedA
    else if dependentsA != dependentsB then dependentsB - dependentsA
    else U.CompareFrom(FT.NonEmptyOr(sinceA, "9"), FT.NonEmptyOr(sinceB, "9"), 0)
  }

  function IssueOrder(repoA: string, repoB: string, numberA: int, numberB: int): int
  {
    if U.CompareFrom(repoA, repoB, 0) != 0 then U.CompareFrom(repoA, repoB, 0) else numberA - numberB
  }

  // The list's Basecamp table (GH #41): a todo's Site is its hub's first `sites` entry, else the
  // hub id; rows by site, then newest first.
  function SiteOf(sites: seq<string>, hub: string): string { if |sites| > 0 then sites[0] else hub }

  function TodoOrder(siteA: string, siteB: string, updatedA: string, updatedB: string): int
  {
    if U.CompareFrom(siteA, siteB, 0) != 0 then U.CompareFrom(siteA, siteB, 0) else U.CompareFrom(updatedB, updatedA, 0)
  }

  // work/list.json (GH #47): the ordered rows go in groups, a new group where the key (a todo's
  // site, an issue's repo) differs from the row before; the first row always starts one.
  predicate StartsGroup(first: bool, prevKey: string, key: string) { first || prevKey != key }

  // Rows of one key that are next to each other never split: a key equal to the row before's
  // continues its group.
  lemma SameKeyContinues(key: string)
    ensures !StartsGroup(false, key, key)
  {
  }

  // Digits as Number prints them (leading zeros dropped, one zero kept) are augur-formal's
  // DigitTexts.NumberText.

  function ShortRef(id: string, org: string): string
  {
    var gh := ParseGithubId(id, org);
    if gh.ok then gh.repo + "#" + DT.NumberText(gh.digits) else TodoLabel(id)
  }

  function LabelFrom(s: string, i: nat): string
    decreases |s| - i
  {
    if i >= |s| then ""
    else (if s[i] == '"' then "#quot;" else if s[i] == '<' || s[i] == '>' then "" else s[i..i + 1]) + LabelFrom(s, i + 1)
  }

  function ChartLabel(text: string): string { LabelFrom(text, 0) }

  function ChartTitle(title: string): string
  {
    if |title| > 48 then title[..47] + "\u2026" else title
  }

  function ChartRef(id: string): string
  {
    var gh := ParseGithubId(id, "");
    if !gh.ok then TodoLabel(id) else id[3..U.LastIndexOfCode(id, 45, |id|)] + "#" + gh.digits
  }

  function ArrowOf(closes: bool): string { if closes then "==>" else "-.->" }

  function HtmlFrom(s: string, i: nat): string
    decreases |s| - i
  {
    if i >= |s| then ""
    else
      (if s[i] == '&' then "&amp;" else if s[i] == '<' then "&lt;" else if s[i] == '>' then "&gt;" else s[i..i + 1]) +
      HtmlFrom(s, i + 1)
  }

  function HtmlText(text: string): string { HtmlFrom(text, 0) }

  function IssueKind(isPull: bool): string { if isPull then "pull" else "issue" }
  function StatusOf(closed: bool): string { if closed then "closed" else "open" }

  // GH102 c1: a fetched Basecamp todo's status: closed when it came back completed or trashed
  // (Basecamp.TodoClosed), so the import removes its item from work/ (ImportStepOf).
  function TodoStatus(completed: bool, trashed: bool): string { StatusOf(Basecamp.TodoClosed(completed, trashed)) }

  lemma TrashedTodoImportsClosed()
    ensures TodoStatus(false, true) == "closed" && TodoStatus(true, false) == "closed"
    ensures TodoStatus(false, false) == "open"
  {
  }

  // The old import read `completed` alone, so a deleted todo came back open (GH102).
  function OldTodoStatus(completed: bool, trashed: bool): string { StatusOf(completed) }

  lemma OldTodoStatusKeepsTrashedOpen()
    ensures OldTodoStatus(false, true) == "open" && TodoStatus(false, true) == "closed"
  {
  }

  // A synced repo's item that is no longer open: `<prefix><digits>`, not among the open ones.
  predicate IsClosedItem(id: string, prefix: string, open: bool)
  {
    U.StartsWithAt(id, prefix, 0) && |id| > |prefix| && D.AllDigits(id[|prefix|..]) && !open
  }

  function OrUnknown(name: string): string { FT.NonEmptyOr(name, "unknown") }

  function HubIdFor(projectName: string, project: string): string
  {
    FT.NonEmptyOr(TF.HyphenSlug(projectName), "basecamp-" + project)
  }

  // A comment's plain text, each `<br\s*\/?>` (any case) a newline, is augur-formal's
  // TextForms.BreaksAsNewlines.

  // ---------------------------------------------------------------- check log and staleness (GH34)
  // Every check the pane runs is a line in work/check.log, as every refresh is a line in
  // work/sync.log, both `<time> <trigger> ok|failed …`. A line records a success when its third
  // word is exactly `ok`. work/ is stale when no ok check and no ok sync is within three check
  // intervals: no session was checking, or every check failed. An ok check counts even when it
  // started no sync, so a quiet stretch with nothing to sync is current.

  predicate IsOkLogLine(line: string)
  {
    var a := U.WordEnd(line, 0);
    a < |line| &&
    var b := U.WordEnd(line, a + 1);
    b + 3 <= |line| && line[b..b + 3] == " ok" &&
    (b + 3 == |line| || (b + 4 <= |line| && line[b + 3..b + 4] == " "))
  }

  // GH34 c-ok: the logs' own success and failure lines.
  lemma OkLogLineExamples()
    ensures IsOkLogLine("t a ok")
    ensures IsOkLogLine("t a ok 3s")
    ensures !IsOkLogLine("t a failed 3s")
    ensures !IsOkLogLine("t a okay")
    ensures !IsOkLogLine("t ok")
    ensures !IsOkLogLine("t a partial 3s")
  {
    // GH35: a sync that could not read Basecamp logs `partial`, which is not a success
    assert U.WordEnd("t a partial 3s", 0) == 1;
    assert U.WordEnd("t a partial 3s", 2) == 3;
    assert "t a partial 3s"[3..6] == " pa";
    assert U.WordEnd("t a ok", 0) == 1;
    assert U.WordEnd("t a ok", 2) == 3;
    assert U.WordEnd("t a ok 3s", 0) == 1;
    assert U.WordEnd("t a ok 3s", 2) == 3;
    assert U.WordEnd("t a failed 3s", 0) == 1;
    assert U.WordEnd("t a failed 3s", 2) == 3;
    assert "t a failed 3s"[3..6] == " fa";
    assert U.WordEnd("t a okay", 0) == 1;
    assert U.WordEnd("t a okay", 2) == 3;
    assert "t a okay"[6..7] == "a";
    assert U.WordEnd("t ok", 0) == 1;
    assert U.WordEnd("t ok", 2) == 4;
  }

  const StaleIntervals: int := 3

  // The later of the last ok check and the last ok sync, among those that exist.
  function LatestOk(hasCheck: bool, checkMs: int, hasSync: bool, syncMs: int): int
  {
    if !hasSync || (hasCheck && checkMs > syncMs) then checkMs else syncMs
  }

  predicate IsWorkStale(hasCheck: bool, checkMs: int, hasSync: bool, syncMs: int, now: int, minutes: int)
  {
    !(hasCheck || hasSync) ||
    now - LatestOk(hasCheck, checkMs, hasSync, syncMs) > StaleIntervals * minutes * 60000
  }

  // GH34 c-stale: with nothing recorded, work/ is stale.
  lemma NothingRecordedIsStale(checkMs: int, syncMs: int, now: int, minutes: int)
    ensures IsWorkStale(false, checkMs, false, syncMs, now, minutes)
  {
  }

  // GH34 c-stale: an ok check within three intervals keeps work/ current, however old the sync
  // (a quiet stretch); so does an ok sync.
  lemma RecentOkIsCurrent(hasCheck: bool, checkMs: int, hasSync: bool, syncMs: int, now: int, minutes: int)
    requires (hasCheck && now - checkMs <= StaleIntervals * minutes * 60000) ||
             (hasSync && now - syncMs <= StaleIntervals * minutes * 60000)
    ensures !IsWorkStale(hasCheck, checkMs, hasSync, syncMs, now, minutes)
  {
  }

  // GH34 c-stale: when every record there is is older than three intervals, work/ is stale.
  lemma AllOldIsStale(hasCheck: bool, checkMs: int, hasSync: bool, syncMs: int, now: int, minutes: int)
    requires hasCheck ==> now - checkMs > StaleIntervals * minutes * 60000
    requires hasSync ==> now - syncMs > StaleIntervals * minutes * 60000
    ensures IsWorkStale(hasCheck, checkMs, hasSync, syncMs, now, minutes)
  {
  }

  // Refuted: before GH34 nothing was ever flagged, so the 2026-11-24 gap (9 h 45 min since the
  // last sync, at 5-minute checks, no check recorded) went unseen.
  predicate OldIsWorkStale(hasCheck: bool, checkMs: int, hasSync: bool, syncMs: int, now: int, minutes: int)
  {
    false
  }

  // A log line is one line: each line end in a detail becomes a space, so error text can never
  // split an entry or forge one that reads ok (the review's finding): augur-formal's
  // TextForms.OneLine, proved to leave no line end (OneLineHasNoLineEnd).

  // Appending is atomic; the file is trimmed back to the last 200 lines only past 400.
  predicate LogOverflows(lines: int) { lines > 400 }

  lemma OldMissedTheGap()
    ensures !OldIsWorkStale(false, 0, true, 0, 35100000, 5)
    ensures IsWorkStale(false, 0, true, 0, 35100000, 5)
  {
  }

  // ---------------------------------------------------------------- feedback counts (GH76)
  // Sync counts each site's open feedback reports (reviewCd 704) and hands them to `work refresh
  // --feedback`: one count per site read. LIST.md's feedback table and list.json's `feedback` are
  // the sites with an open report, most first, then by site id; the total is their sum. A refresh
  // given no counts (feedback not read) keeps the last counts it wrote, with their read time,
  // rather than clearing them; with none before, there is no feedback section.

  datatype FeedbackSite = FeedbackSite(site: string, count: int)

  // The sites from i on with an open report, in their order.
  function OpenSitesFrom(sites: seq<FeedbackSite>, i: nat): seq<FeedbackSite>
    decreases |sites| - i
  {
    if i >= |sites| then []
    else (if sites[i].count > 0 then [sites[i]] else []) + OpenSitesFrom(sites, i + 1)
  }

  function OpenSites(sites: seq<FeedbackSite>): seq<FeedbackSite> { OpenSitesFrom(sites, 0) }

  // GH76 c-open: a site is listed exactly when it was read with an open report.
  lemma OpenSitesAreTheOpenOnes(sites: seq<FeedbackSite>, i: nat, x: FeedbackSite)
    ensures x in OpenSitesFrom(sites, i) <==> x.count > 0 && exists k :: i <= k < |sites| && sites[k] == x
    decreases |sites| - i
  {
    if i < |sites| {
      OpenSitesAreTheOpenOnes(sites, i + 1, x);
      if sites[i] == x {}
    }
  }

  // Most reports first; sites with as many by site id.
  function FeedbackOrder(countA: int, countB: int, siteA: string, siteB: string): int
  {
    if countA != countB then countB - countA else U.CompareFrom(siteA, siteB, 0)
  }

  // GH76 c-order: a site with more open reports comes first; equal counts go by site id, and
  // two rows compare equal only when they are the same row.
  lemma MoreReportsFirst(countA: int, countB: int, siteA: string, siteB: string)
    ensures countA > countB ==> FeedbackOrder(countA, countB, siteA, siteB) < 0
    ensures countA == countB ==> FeedbackOrder(countA, countB, siteA, siteB) == U.CompareFrom(siteA, siteB, 0)
    ensures FeedbackOrder(countA, countB, siteA, siteB) == -FeedbackOrder(countB, countA, siteB, siteA)
    ensures FeedbackOrder(countA, countB, siteA, siteB) == 0 <==> countA == countB && siteA == siteB
  {
    FF.CompareFromFacts(siteA, siteB);
  }

  function FeedbackTotalFrom(sites: seq<FeedbackSite>, i: nat): int
    decreases |sites| - i
  {
    if i >= |sites| then 0 else sites[i].count + FeedbackTotalFrom(sites, i + 1)
  }

  function FeedbackTotal(sites: seq<FeedbackSite>): int { FeedbackTotalFrom(sites, 0) }

  // GH76 c-total: the total of the listed sites counts every open report of every site read,
  // and is above 0 exactly when some site is listed.
  lemma TotalCountsEveryOpenReport(sites: seq<FeedbackSite>, i: nat)
    ensures FeedbackTotalFrom(OpenSitesFrom(sites, i), 0) == PositiveFrom(sites, i)
    ensures FeedbackTotalFrom(OpenSitesFrom(sites, i), 0) > 0 <==> |OpenSitesFrom(sites, i)| > 0
    decreases |sites| - i
  {
    if i < |sites| {
      TotalCountsEveryOpenReport(sites, i + 1);
      TotalOfAppend(if sites[i].count > 0 then [sites[i]] else [], OpenSitesFrom(sites, i + 1));
    }
  }

  function PositiveFrom(sites: seq<FeedbackSite>, i: nat): int
    decreases |sites| - i
  {
    if i >= |sites| then 0 else (if sites[i].count > 0 then sites[i].count else 0) + PositiveFrom(sites, i + 1)
  }

  lemma TotalOfAppend(a: seq<FeedbackSite>, b: seq<FeedbackSite>)
    ensures FeedbackTotalFrom(a + b, 0) == FeedbackTotalFrom(a, 0) + FeedbackTotalFrom(b, 0)
    decreases |a|
  {
    if |a| > 0 {
      TotalShift(a + b);
      TotalShift(a);
      assert (a + b)[0] == a[0];
      assert (a + b)[1..] == a[1..] + b;
      TotalOfAppend(a[1..], b);
      calc {
        FeedbackTotalFrom(a + b, 0);
        a[0].count + FeedbackTotalFrom((a + b)[1..], 0);
        a[0].count + FeedbackTotalFrom(a[1..] + b, 0);
        a[0].count + FeedbackTotalFrom(a[1..], 0) + FeedbackTotalFrom(b, 0);
      }
    } else {
      assert a + b == b;
    }
  }

  lemma TotalShift(s: seq<FeedbackSite>)
    requires |s| > 0
    ensures FeedbackTotalFrom(s, 0) == s[0].count + FeedbackTotalFrom(s[1..], 0)
  {
    TotalFromSlice(s, 1);
  }

  lemma TotalFromSlice(s: seq<FeedbackSite>, i: nat)
    requires i <= |s|
    ensures FeedbackTotalFrom(s, i) == FeedbackTotalFrom(s[i..], 0)
    decreases |s| - i
  {
    if i < |s| {
      TotalFromSlice(s, i + 1);
      assert s[i..][1..] == s[i + 1..];
      TotalFromSlice(s[i..], 1);
    }
  }

  // Which counts a refresh writes: the ones it was given, else the last ones written, else none.
  datatype FeedbackSource = ReadNow | KeptLast | NoFeedback

  function FeedbackSourceOf(read: bool, hasPrevious: bool): FeedbackSource
  {
    if read then ReadNow else if hasPrevious then KeptLast else NoFeedback
  }

  // GH76 c-keep: a refresh that was given no counts keeps the last ones, never clears them; one
  // given counts writes them, whatever was there.
  lemma UnreadKeepsLastCounts(hasPrevious: bool)
    ensures hasPrevious ==> FeedbackSourceOf(false, true) == KeptLast
    ensures FeedbackSourceOf(true, hasPrevious) == ReadNow
    ensures FeedbackSourceOf(false, false) == NoFeedback
  {
  }

  // Refuted: writing only what this refresh was given clears the last counts whenever a Sync could
  // not read feedback (no connector), so LIST.md and list.json would lose them.
  function OldFeedbackSourceOf(read: bool, hasPrevious: bool): FeedbackSource
  {
    if read then ReadNow else NoFeedback
  }

  lemma OldClearedTheLastCounts()
    ensures OldFeedbackSourceOf(false, true) == NoFeedback
    ensures FeedbackSourceOf(false, true) == KeptLast
  {
  }

  // ---------------------------------------------------------------- feedback items (GH91)
  // Each feedback report Sync reads becomes an item in the hub whose `sites` lists its site, with
  // id `fb-<agrint|agrsite>-<site>-<feedbackUid>`. It is open while new (reviewCd 704) and closed
  // once reviewed (1185), and kept either way, so the work it became stays linked. A site read in
  // full drops the items of reports it no longer lists; a site not read keeps its items. `links`,
  // set by hand, survive every Sync: the link step adds them to what the item's text references.

  function FeedbackListName(fromSite: bool): string { if fromSite then "agrsite" else "agrint" }

  // Every item id of one list on one site starts with this.
  function FeedbackPrefix(fromSite: bool, site: string): string
  {
    "fb-" + FeedbackListName(fromSite) + "-" + site + "-"
  }

  function FeedbackId(fromSite: bool, site: string, uid: string): string
  {
    FeedbackPrefix(fromSite, site) + uid
  }

  // GH91 c-one: one item per report. A report's id (its list, site and uid, the uid digits as
  // the API's integer feedbackUid) names no other report's item, even when a site id holds `-`.
  lemma OneItemPerReport(f1: bool, s1: string, u1: string, f2: bool, s2: string, u2: string)
    requires D.AllDigits(u1) && D.AllDigits(u2)
    requires FeedbackId(f1, s1, u1) == FeedbackId(f2, s2, u2)
    ensures f1 == f2 && s1 == s2 && u1 == u2
  {
    var a := FeedbackId(f1, s1, u1);
    var head := "fb-" + FeedbackListName(f1) + "-";
    var head2 := "fb-" + FeedbackListName(f2) + "-";
    assert a == head + (s1 + "-" + u1);
    assert a == head2 + (s2 + "-" + u2);
    assert a[6] == head[6] == (if f1 then 's' else 'i');
    assert a[6] == head2[6] == (if f2 then 's' else 'i');
    assert head == head2;
    assert s1 + "-" + u1 == a[|head|..];
    assert s2 + "-" + u2 == a[|head|..];
    // The digits after the last `-` are the uid, and the text before it the site.
    DT.SplitBeforeLastDash(s1, u1, s2, u2);
  }

  // GH91 c-valid: the id of a report on a site whose id is an id is itself an id, so `work
  // validate` accepts the item.
  lemma FeedbackIdIsAnId(fromSite: bool, site: string, uid: string)
    requires IsId(site) && D.AllDigits(uid) && |uid| > 0
    ensures IsId(FeedbackId(fromSite, site, uid))
  {
    var id := FeedbackId(fromSite, site, uid);
    var n := |FeedbackPrefix(fromSite, site)|;
    var h := |"fb-" + FeedbackListName(fromSite) + "-"|;
    forall k | 1 <= k < |id| ensures IdChar(id[k] as int)
    {
      if k < h {
      } else if k < h + |site| {
        assert id[k] == site[k - h];
      } else if k < n {
      } else {
        assert id[k] == uid[k - n];
      }
    }
  }

  // A report's hub is named for its site id (the owner, 2026-12-10: "the siteId is the link
  // between everything"): `hubs/<siteId>/`, created when missing. A site id that is not an id gives
  // no hub, and its reports are skipped, so a Sync never writes a hub `work validate` rejects.
  function SiteHub(siteId: string): string { if IsId(siteId) then siteId else "" }

  // GH91 c-hub: a report's hub is its own site id, or none; never another site's hub.
  lemma HubIsTheSiteId(siteId: string)
    ensures SiteHub(siteId) == siteId || SiteHub(siteId) == ""
    ensures IsId(siteId) ==> SiteHub(siteId) == siteId
    ensures !IsId(siteId) ==> SiteHub(siteId) == ""
    ensures SiteHub(siteId) != "" ==> IsId(SiteHub(siteId))
  {
  }

  // Refuted: the first hub whose `sites` listed the site (`listing`). No hub in work/ set
  // `sites`, so every report had no hub and nothing was written.
  function OldSiteHub(listing: seq<string>, siteId: string): string
  {
    if |listing| > 0 then listing[0] else ""
  }

  lemma OldSiteHubFoundNone()
    ensures OldSiteHub([], "site-a") == ""
    ensures SiteHub("site-a") == "site-a"
  {
  }

  // Review state: reviewed for 1185, new for anything else (704, or a code not yet known), so a
  // report is never hidden by a code this model does not name.
  function ReviewOf(reviewCd: int): string { if reviewCd == 1185 then "reviewed" else "new" }

  function FeedbackStatus(reviewCd: int): string { StatusOf(reviewCd == 1185) }

  // GH91 c-reviewed: a reviewed report's item is closed and says reviewed; a new one is open.
  lemma ReviewedIsClosed(reviewCd: int)
    ensures FeedbackStatus(1185) == "closed" && ReviewOf(1185) == "reviewed"
    ensures FeedbackStatus(704) == "open" && ReviewOf(704) == "new"
    ensures FeedbackStatus(reviewCd) == "closed" <==> ReviewOf(reviewCd) == "reviewed"
  {
  }

  // A report's item is gone when its site was read in full and no longer lists it.
  predicate IsGoneReport(id: string, prefix: string, read: bool, listed: bool)
  {
    read && IsClosedItem(id, prefix, listed)
  }

  // GH91 c-keep: a site not read keeps every item, and a report still listed keeps its item.
  lemma UnreadOrListedStays(id: string, prefix: string, read: bool, listed: bool)
    ensures !IsGoneReport(id, prefix, false, listed)
    ensures !IsGoneReport(id, prefix, read, true)
  {
  }

  // GH91 c-own: a site's pass removes only its own list's reports: never an item of another
  // site or list (a site whose id starts with this one's included).
  lemma OnlyThisSitesReports(f: bool, site: string, f2: bool, other: string, uid: string, read: bool, listed: bool)
    requires D.AllDigits(uid)
    requires f != f2 || site != other
    ensures !IsGoneReport(FeedbackId(f2, other, uid), FeedbackPrefix(f, site), read, listed)
  {
    var id := FeedbackId(f2, other, uid);
    var p := FeedbackPrefix(f, site);
    if IsGoneReport(id, p, read, listed) {
      assert id == p + id[|p|..];
      assert id == FeedbackId(f, site, id[|p|..]);
      OneItemPerReport(f, site, id[|p|..], f2, other, uid);
    }
  }

  // An item's `related`: what its text references (derived), then each hand-set link not
  // already there, in order: augur-formal's Lists.AppendNew(derived, links, 0).
  // GH91 c-links (Lists.AppendNewHolds): every hand-set link and every derived reference is in
  // `related`, nothing else is, and none is there twice.
  //
  // The graph's edges for an item's hand-set links: each link its text does not already give,
  // once, in order: Lists.NewItems(derived, [], links, 0). graph.json and the chart draw them
  // beside the text's edges, so a report connects to the todo and the issue it became.
  // GH91 c-edges (Lists.NewItemsHolds): exactly the hand-set links the text does not give, none
  // twice. GH91 c-same (Lists.AppendNewIsBaseThenNewItems): `related` is the text's references,
  // then exactly the link edges' targets, so the digest and the graph name the same links.

  // Refuted: the link step set `related` from the text alone, so a link set by hand was gone
  // after the next Sync.
  function OldRelated(derived: seq<string>, links: seq<string>): seq<string> { derived }

  lemma OldLinkStepDroppedHandLinks()
    ensures "bc-todo-1" !in OldRelated([], ["bc-todo-1"])
    ensures "bc-todo-1" in L.AppendNew([], ["bc-todo-1"], 0)
  {
    L.AppendNewHolds([], ["bc-todo-1"], 0, "bc-todo-1");
  }

  // Refuted: the graph's edges came from the text alone, so a link set by hand drew nothing.
  function OldLinkEdges(derived: seq<string>, links: seq<string>): seq<string> { [] }

  lemma OldGraphDroppedHandLinks()
    ensures "bc-todo-1" !in OldLinkEdges([], ["bc-todo-1"])
    ensures "bc-todo-1" in L.NewItems([], [], ["bc-todo-1"], 0)
  {
    L.NewItemsHolds([], [], ["bc-todo-1"], 0, "bc-todo-1");
  }

  // `^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}$`: the API's mysql-datetime (dateCreated) is augur-formal's
  // UtilsShapes.SqlDateTimeShape (not Timestamps.IsDateTime, which also checks the calendar).

  // The shape, part by part: the date, " ", and two-digit hours, minutes and seconds.
  lemma SqlShapeIsParts(s: string)
    ensures US.SqlDateTimeShape(s) == (|s| == 19 && DayPart(s) && U.StartsWithAt(s, " ", 10) && TS.DigitsAt(s, 11, 2) &&
      U.StartsWithAt(s, ":", 13) && TS.DigitsAt(s, 14, 2) && U.StartsWithAt(s, ":", 16) && TS.DigitsAt(s, 17, 2))
  {
    if |s| == 19 {
      assert s[4..5] == [s[4]] && s[7..8] == [s[7]] && s[10..11] == [s[10]];
      assert s[13..14] == [s[13]] && s[16..17] == [s[16]];
      if DayPart(s) && U.StartsWithAt(s, " ", 10) && TS.DigitsAt(s, 11, 2) && U.StartsWithAt(s, ":", 13) &&
        TS.DigitsAt(s, 14, 2) && U.StartsWithAt(s, ":", 16) && TS.DigitsAt(s, 17, 2)
      {
        forall k: nat | k < 19 ensures US.SqlDateTimeAt(s, k) { }
      }
      if US.SqlDateTimeShape(s) {
        assert US.SqlDateTimeAt(s, 4) && US.SqlDateTimeAt(s, 7) && US.SqlDateTimeAt(s, 10);
        assert US.SqlDateTimeAt(s, 13) && US.SqlDateTimeAt(s, 16);
        forall k | 0 <= k < 19 && k != 4 && k != 7 && k != 10 && k != 13 && k != 16
          ensures F.DigitCode(s[k] as int)
        {
          assert US.SqlDateTimeAt(s, k);
        }
      }
    }
  }

  // An item's time from the API's: the space as `T`, and `Z`, since the API's times are UTC (the
  // owner, 2026-12-17), so every reader takes the same moment from it; anything else as it is,
  // for validate to judge.
  function WhenOf(s: string): string
  {
    if US.SqlDateTimeShape(s) then s[..10] + "T" + s[11..] + "Z" else s
  }

  // GH91 c-when: a report's dates are valid item times, and a valid time is left alone.
  lemma DateTimeIsAWhen(s: string)
    ensures US.SqlDateTimeShape(s) ==> IsWhen(WhenOf(s))
    ensures IsWhen(s) ==> WhenOf(s) == s
  {
    SqlShapeIsParts(s);
    if US.SqlDateTimeShape(s) {
      var w := WhenOf(s);
      assert |w| == 20 && w[19] == 'Z';
      assert forall k :: 0 <= k < 19 && k != 10 ==> s[k] == w[k];
      assert w[4..5] == s[4..5] && w[7..8] == s[7..8] && w[13..14] == s[13..14] && w[16..17] == s[16..17];
      assert w[10..11] == "T";
      assert AfterSeconds(w, 16) == 19;
      assert U.StartsWithAt(w, "Z", 19) && AfterZone(w, 19) == 20;
    }
    if IsWhen(s) && US.SqlDateTimeShape(s) {
      assert s[10..11] == " ";
    }
  }

  // A report's title: its question on one line, trimmed; else its kind; else "feedback report".
  function FeedbackTitle(kind: string, question: string): string
  {
    var t := U.Trim(TF.OneLine(question));
    if |t| > 0 then t else if |kind| > 0 then kind else "feedback report"
  }

  // GH91 c-title: a report's item always has a title, so `work validate` never fails on one.
  lemma FeedbackTitleIsNeverEmpty(kind: string, question: string)
    ensures |FeedbackTitle(kind, question)| > 0
  {
  }

  // Whether a report can become an item `work validate` accepts: its site id names a hub, its
  // created time is a time, and its updated time is one or is missing (then created is used).
  // Any other report is skipped and named, so one bad record never fails the whole Sync.
  datatype ReportCheck = ReportOk | BadSite | BadDate

  function ReportCheckOf(siteId: string, created: string, updated: string): ReportCheck
  {
    if SiteHub(siteId) == "" then BadSite
    else if IsWhen(WhenOf(created)) && (updated == "" || IsWhen(WhenOf(updated))) then ReportOk
    else BadDate
  }

  // GH91 c-skip: a report written as an item has a valid hub, created and updated time.
  lemma WrittenReportIsValid(siteId: string, created: string, updated: string)
    requires ReportCheckOf(siteId, created, updated) == ReportOk
    ensures IsId(SiteHub(siteId)) && SiteHub(siteId) == siteId
    ensures IsWhen(WhenOf(created))
    ensures IsWhen(if updated == "" then WhenOf(created) else WhenOf(updated))
  {
    HubIsTheSiteId(siteId);
  }

  // Refuted: every report with a hub was written, so an empty dateCreated made an item with no
  // created time, `work validate` failed, and so did the whole Sync.
  function OldReportCheckOf(siteId: string, created: string, updated: string): ReportCheck
  {
    if SiteHub(siteId) == "" then BadSite else ReportOk
  }

  lemma OldWroteABadDate()
    ensures OldReportCheckOf("site-a", "", "") == ReportOk && !IsWhen(WhenOf(""))
    ensures ReportCheckOf("site-a", "", "") == BadDate
  {
  }

  // An item needs a url unless it is a feedback report, which has no page of its own.
  predicate NeedsUrl(source: string) { source != "augur" }

  lemma OnlyReportsGoWithoutAUrl()
    ensures NeedsUrl("github") && NeedsUrl("basecamp") && !NeedsUrl("augur")
  {
  }
}
