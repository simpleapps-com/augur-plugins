// Facts about augur-formal's definitions that the models here need and the package does not state
// (wiki Proofs, "augur-formal is primary"). Hand-written Dafny. Each is about the package's own
// functions: the models use those functions directly, and these lemmas let a proof pin what they
// return.

module FormalFacts {
  import U = AugurFormal.Utils
  import F = AugurFormal.Foundation
  import S = AugurFormal.Scans

  // ---------------------------------------------------------------- trim
  // Trimming the start drops the leading run of spaces, to a.
  lemma TrimStartSkips(s: string, a: nat)
    requires a <= |s|
    requires forall k :: 0 <= k < a ==> F.JsSpace(s[k])
    requires a == |s| || !F.JsSpace(s[a])
    ensures U.TrimStart(s) == s[a..]
    decreases a
  {
    if a > 0 {
      TrimStartSkips(s[1..], a - 1);
      assert s[1..][a - 1..] == s[a..];
    }
  }

  // Trimming the end keeps a prefix, cut where a run of spaces reaches the end.
  lemma TrimEndIsPrefix(s: string) returns (k: nat)
    ensures k <= |s| && U.TrimEnd(s) == s[..k]
    ensures k < |s| ==> F.JsSpace(s[k])
    decreases |s|
  {
    if |s| == 0 {
      k := 0;
    } else if F.JsSpace(s[|s| - 1]) {
      var r := s[..|s| - 1];
      k := TrimEndIsPrefix(r);
      assert r[..k] == s[..k];
      if k < |r| { assert r[k] == s[k]; }
    } else {
      k := |s|;
      assert s[..|s|] == s;
    }
  }

  // Trimming the end of s cuts it at e when everything from e is a space and s[e - 1] is not.
  lemma TrimEndAt(s: string, e: nat)
    requires e <= |s|
    requires forall k :: e <= k < |s| ==> F.JsSpace(s[k])
    requires e == 0 || !F.JsSpace(s[e - 1])
    ensures U.TrimEnd(s) == s[..e]
    decreases |s|
  {
    if |s| > e {
      var r := s[..|s| - 1];
      TrimEndAt(r, e);
      assert r[..e] == s[..e];
    } else {
      assert s[..e] == s;
    }
  }

  // Trim pinned: s[a..e] when s[..a] and s[e..] are spaces and a and e - 1 are not.
  lemma TrimIs(s: string, a: nat, e: nat)
    requires a <= e <= |s|
    requires forall k :: 0 <= k < a ==> F.JsSpace(s[k])
    requires a == |s| || !F.JsSpace(s[a])
    requires forall k :: e <= k < |s| ==> F.JsSpace(s[k])
    requires e == a || !F.JsSpace(s[e - 1])
    ensures U.Trim(s) == s[a..e]
  {
    TrimStartSkips(s, a);
    var u := s[a..];
    forall k | e - a <= k < |u| ensures F.JsSpace(u[k]) { assert u[k] == s[a + k]; }
    if e > a { assert u[e - a - 1] == s[e - 1]; }
    TrimEndAt(u, e - a);
    assert u[..e - a] == s[a..e];
  }

  // ---------------------------------------------------------------- runs
  lemma SpaceRunEndSpaces(s: string, i: nat)
    requires i <= |s|
    ensures forall k :: i <= k < U.SpaceRunEnd(s, i) ==> F.JsSpace(s[k])
    decreases |s| - i
  {
    if i < |s| && F.JsSpace(s[i]) { SpaceRunEndSpaces(s, i + 1); }
  }

  // The whitespace run is the general scan over JsSpaceCode.
  lemma SpaceRunEndIsScan(s: string, i: nat)
    requires i <= |s|
    ensures U.SpaceRunEnd(s, i) == S.ScanEnd(s, i, F.JsSpaceCode)
  {
    SpaceRunEndSpaces(s, i);
    S.ScanEndIs(s, i, U.SpaceRunEnd(s, i), F.JsSpaceCode);
  }

  lemma WordEndStops(s: string, i: nat)
    requires i <= |s|
    ensures U.WordEnd(s, i) == |s| || F.JsSpace(s[U.WordEnd(s, i)])
    ensures forall k :: i <= k < U.WordEnd(s, i) ==> !F.JsSpace(s[k])
    decreases |s| - i
  {
    if i < |s| && !F.JsSpace(s[i]) { WordEndStops(s, i + 1); }
  }

  // A word ends at the same place in a prefix cut at a space or at the end.
  lemma WordEndInPrefix(s: string, m: nat, i: nat)
    requires i <= m <= |s|
    requires m == |s| || F.JsSpace(s[m])
    ensures U.WordEnd(s[..m], i) == U.WordEnd(s, i)
    decreases m - i
  {
    if i < m {
      assert s[..m][i] == s[i];
      if !F.JsSpace(s[i]) { WordEndInPrefix(s, m, i + 1); }
    }
  }

  lemma WordEndShift(s: string, a: nat, i: nat)
    requires a + i <= |s|
    ensures U.WordEnd(s[a..], i) + a == U.WordEnd(s, a + i)
    decreases |s| - a - i
  {
    if a + i < |s| {
      assert s[a..][i] == s[a + i];
      if !F.JsSpace(s[a + i]) { WordEndShift(s, a, i + 1); }
    }
  }

  // ---------------------------------------------------------------- order
  // From i on, two texts compare 0 exactly when their rests are equal.
  lemma CompareFromIsEqual(a: string, b: string, i: nat)
    requires i <= |a| && i <= |b|
    ensures U.CompareFrom(a, b, i) == 0 <==> a[i..] == b[i..]
    decreases |a| - i
  {
    if i < |a| && i < |b| {
      assert a[i..] == [a[i]] + a[i + 1..] && b[i..] == [b[i]] + b[i + 1..];
      if a[i] == b[i] {
        CompareFromIsEqual(a, b, i + 1);
      } else {
        assert a[i..][0] != b[i..][0];
      }
    } else if i < |a| || i < |b| {
      assert |a[i..]| != |b[i..]|;
    }
  }

  // The text order: swapping flips the sign, and 0 means equal.
  lemma CompareFromFacts(a: string, b: string)
    ensures U.CompareFrom(a, b, 0) == -U.CompareFrom(b, a, 0)
    ensures U.CompareFrom(a, b, 0) == 0 <==> a == b
  {
    U.CompareFromIsAnOrder(a, b, 0);
    CompareFromIsEqual(a, b, 0);
    assert a[0..] == a && b[0..] == b;
  }

  // ---------------------------------------------------------------- searches
  // IncludesFrom one step at a time: x is at i, or from i + 1 on.
  lemma IncludesFromStep(s: string, x: string, i: nat)
    requires i <= |s|
    ensures U.IncludesFrom(s, x, i) ==
      (i + |x| <= |s| && (s[i..i + |x|] == x || (i < |s| && U.IncludesFrom(s, x, i + 1))))
  {
    if i + |x| > |s| {
      forall k | i <= k <= |s| ensures !U.StartsWithAt(s, x, k) { }
    } else if i == |s| {
      assert U.StartsWithAt(s, x, |s|);
    } else {
      if U.IncludesFrom(s, x, i) {
        var k :| i <= k <= |s| && U.StartsWithAt(s, x, k);
        if k > i { assert U.IncludesFrom(s, x, i + 1); }
      }
      if U.IncludesFrom(s, x, i + 1) {
        var k :| i + 1 <= k <= |s| && U.StartsWithAt(s, x, k);
        assert i <= k;
      }
      if s[i..i + |x|] == x { assert U.StartsWithAt(s, x, i); }
    }
  }

  // The last code before end: the one found holds it, and none after it does.
  lemma LastIndexOfCodeFacts(s: string, code: int, end: nat)
    requires end <= |s|
    ensures U.LastIndexOfCode(s, code, end) >= 0 ==> s[U.LastIndexOfCode(s, code, end)] as int == code
    ensures forall k :: U.LastIndexOfCode(s, code, end) < k < end ==> s[k] as int != code
    decreases end
  {
    if end > 0 && s[end - 1] as int != code { LastIndexOfCodeFacts(s, code, end - 1); }
  }

  // The first index from i holding x, or -1 when none does.
  lemma ItemIndexFromFacts(xs: seq<string>, x: string, i: nat)
    requires i <= |xs|
    ensures U.ItemIndexFrom(xs, x, i) == -1 || (i <= U.ItemIndexFrom(xs, x, i) < |xs| && xs[U.ItemIndexFrom(xs, x, i)] == x)
    ensures forall k :: i <= k < (if U.ItemIndexFrom(xs, x, i) == -1 then |xs| else U.ItemIndexFrom(xs, x, i)) ==> xs[k] != x
    decreases |xs| - i
  {
    if i < |xs| && xs[i] != x { ItemIndexFromFacts(xs, x, i + 1); }
  }
}
