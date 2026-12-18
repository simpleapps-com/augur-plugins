// Links plugins/augur-build/skills/augur-services/scripts/openapi-rules.ts (its proved .dfy) to the
// model, models/OpenApi.dfy: every exported rule decides exactly what the model says. The code
// reads code units in place; the model reads slices.
include "../../plugins/augur-build/skills/augur-services/scripts/openapi-rules.dfy"
include "../OpenApi.dfy"

// augur-formal, loaded from its `.doo` by `pnpm proofs` (wiki Proofs).
import OpenApiUtils = AugurFormal.Utils

lemma IsLocalRefMatchesModel(ref: string)
  ensures isLocalRef(ref) == OpenApi.IsLocalRef(ref)
{
}

lemma DecodeFromMatchesModel(t: string, i: nat)
  requires i <= |t|
  ensures decodeFrom(t, i) == OpenApi.Decode(t[i..])
  decreases |t| - i
{
  if i < |t| {
    var rest := t[i..];
    if i + 1 < |t| && t[i] == '~' && (t[i + 1] == '1' || t[i + 1] == '0') {
      DecodeFromMatchesModel(t, i + 2);
      assert rest[2..] == t[i + 2..];
    } else {
      DecodeFromMatchesModel(t, i + 1);
      assert rest[1..] == t[i + 1..];
    }
  }
}

lemma DecodeTokenMatchesModel(t: string)
  ensures decodeToken(t) == OpenApi.Decode(t)
{
  DecodeFromMatchesModel(t, 0);
  assert t[0..] == t;
}

lemma DigitsFromMatchesModel(k: string, i: nat)
  requires i <= |k|
  ensures digitsFrom(k, i) <==> forall j :: i <= j < |k| ==> '0' <= k[j] <= '9'
  decreases |k| - i
{
  if i < |k| { DigitsFromMatchesModel(k, i + 1); }
}

lemma IsArrayIndexMatchesModel(k: string)
  ensures isArrayIndex(k) == OpenApi.IsArrayIndex(k)
{
  if |k| >= 1 { DigitsFromMatchesModel(k, 1); }
}

lemma IsMethodNameMatchesModel(m: string)
  ensures isMethodName(m) == OpenApi.IsMethod(m)
{
}

lemma RefIncludesMatchesModel(s: string, x: string, i: nat)
  requires i <= |s|
  ensures refIncludes(s, x, i) == OpenApiUtils.IncludesFrom(s, x, i)
  decreases |s| - i
{
  if i + |x| <= |s| {
    assert OpenApiUtils.StartsWithAt(s, x, i) <==> s[i..i + |x|] == x;
    if s[i..i + |x|] != x {
      RefIncludesMatchesModel(s, x, i + 1);
      if OpenApiUtils.IncludesFrom(s, x, i) {
        var k :| i <= k <= |s| && OpenApiUtils.StartsWithAt(s, x, k);
        assert k != i;
      }
    }
  } else {
    assert forall k :: i <= k <= |s| ==> !OpenApiUtils.StartsWithAt(s, x, k);
  }
}

lemma IsNearPathMatchesModel(p: string, path: string)
  ensures isNearPath(p, path) == OpenApi.IsNear(p, path)
{
  RefIncludesMatchesModel(p, path, 0);
  RefIncludesMatchesModel(path, p, 0);
}

lemma OpenFromMatchesModel(open: seq<string>, ref: string, i: nat)
  requires i <= |open|
  ensures openFrom(open, ref, i) == (ref in open[i..])
  decreases |open| - i
{
  if i < |open| {
    OpenFromMatchesModel(open, ref, i + 1);
    assert open[i..] == [open[i]] + open[i + 1..];
  }
}

lemma IsCycleMatchesModel(ref: string, open: seq<string>)
  ensures isCycle(ref, open) == OpenApi.IsCycle(ref, open)
{
  OpenFromMatchesModel(open, ref, 0);
  assert open[0..] == open;
}

lemma ExitCodeMatchesModel(o: OpOutcome)
  ensures o == OpOutcome.badArgs ==> exitCode(o) == OpenApi.ExitCode(OpenApi.BadArgs)
  ensures o == OpOutcome.notJson ==> exitCode(o) == OpenApi.ExitCode(OpenApi.NotJson)
  ensures o == OpOutcome.notOpenApi ==> exitCode(o) == OpenApi.ExitCode(OpenApi.NotOpenApi)
  ensures o == OpOutcome.notMethod ==> exitCode(o) == OpenApi.ExitCode(OpenApi.NotMethod)
  ensures o == OpOutcome.noPath ==> exitCode(o) == OpenApi.ExitCode(OpenApi.NoPath)
  ensures o == OpOutcome.noMethod ==> exitCode(o) == OpenApi.ExitCode(OpenApi.NoMethod)
  ensures o == OpOutcome.found ==> exitCode(o) == OpenApi.ExitCode(OpenApi.Found)
{
}
