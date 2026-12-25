// Links plugins/simpleapps-statusline/scripts/usage-rules.ts (its proved .dfy) to the model,
// models/StatusLine.dfy: every exported rule decides exactly what the model says.
include "../../plugins/simpleapps-statusline/scripts/usage-rules.dfy"
include "../StatusLine.dfy"

import StatusUtils = AugurFormal.Utils

lemma GhSlashFromIsPackages(s: string, i: nat)
  ensures ghSlashFrom(s, i) == StatusUtils.IndexOfFrom(s, "/", i)
  decreases |s| - i
{
  if i < |s| {
    assert (s[i..i + 1] == "/") == (s[i] as int == 47);
    if s[i] as int != 47 { GhSlashFromIsPackages(s, i + 1); }
  }
}

lemma GhNameOfMatchesModel(t: string)
  ensures ghNameOf(t) == StatusLine.RepoName(t)
{
  var u := if |t| > 0 && t[|t| - 1] == '/' then t[..|t| - 1] else t;
  assert t[..|t|] == t;
  GhSlashFromIsPackages(u, 0);
  if |u| > 4 { assert u[|u| - 4..|u|] == u[|u| - 4..]; }
}

lemma GhRepoAtMatchesModel(url: string, i: nat)
  ensures ghRepoAt(url, i) == StatusLine.RepoAt(url, i)
{
  var o := i + 11;
  if o <= |url| {
    GhSlashFromIsPackages(url, o);
    var slash := StatusUtils.IndexOfFrom(url, "/", o);
    if slash > o {
      assert url[slash + 1..|url|] == url[slash + 1..];
      GhNameOfMatchesModel(url[slash + 1..]);
    }
  }
}

lemma GhRepoFromMatchesModel(url: string, i: nat)
  requires i <= |url|
  ensures ghRepoFrom(url, i) == StatusLine.RepoFrom(url, i)
  decreases |url| - i
{
  if i < |url| {
    GhRepoAtMatchesModel(url, i);
    if StatusLine.RepoAt(url, i) == "" { GhRepoFromMatchesModel(url, i + 1); }
  }
}

lemma GhRepoOfMatchesModel(url: string)
  ensures ghRepoOf(url) == StatusLine.RepoFrom(url, 0)
{
  GhRepoFromMatchesModel(url, 0);
}

lemma IsEpochSecondsMatchesModel(n: real)
  ensures isEpochSeconds(n) == StatusLine.IsEpochSeconds(n)
{
}

lemma ResetFormMatchesModel(ms: int, now: int, sameDay: bool)
  ensures resetForm(ms, now, sameDay) == ResetForm.time <==> StatusLine.ResetFormOf(ms, now, sameDay) == StatusLine.TimeOfDay
  ensures resetForm(ms, now, sameDay) == ResetForm.weekday <==> StatusLine.ResetFormOf(ms, now, sameDay) == StatusLine.Weekday
  ensures resetForm(ms, now, sameDay) == ResetForm.date <==> StatusLine.ResetFormOf(ms, now, sameDay) == StatusLine.DateOnly
{
}

lemma MeterFillMatchesModel(percent: real)
  ensures meterFill(percent) == StatusLine.MeterFill(percent)
{
}

lemma LevelOfMatchesModel(percent: real)
  ensures levelOf(percent) == Level.high <==> StatusLine.LevelOf(percent) == StatusLine.High
  ensures levelOf(percent) == Level.warn <==> StatusLine.LevelOf(percent) == StatusLine.Warn
  ensures levelOf(percent) == Level.calm <==> StatusLine.LevelOf(percent) == StatusLine.Calm
{
}

lemma WindowElapsedMatchesModel(resetMs: real, now: real, windowMs: real)
  requires windowMs > 0.0 // needed: windowElapsed requires it
  ensures windowElapsed(resetMs, now, windowMs) == StatusLine.PaceExpected(resetMs, now, windowMs)
{
}

lemma WindowLevelMatchesModel(percent: real, resetMs: real, now: real, windowMs: real)
  requires windowMs > 0.0 // needed: windowLevel requires it
  ensures windowLevel(percent, resetMs, now, windowMs) == Level.high <==> StatusLine.WindowLevel(percent, resetMs, now, windowMs) == StatusLine.High
  ensures windowLevel(percent, resetMs, now, windowMs) == Level.warn <==> StatusLine.WindowLevel(percent, resetMs, now, windowMs) == StatusLine.Warn
  ensures windowLevel(percent, resetMs, now, windowMs) == Level.calm <==> StatusLine.WindowLevel(percent, resetMs, now, windowMs) == StatusLine.Calm
{
}

lemma IsFreshMatchesModel(now: int, at: int, ttl: int)
  ensures isFresh(now, at, ttl) == StatusLine.IsFresh(now, at, ttl)
{
}

lemma PruneOfMatchesModel(key: string, hasEntry: bool, now: int, at: int)
  ensures pruneOf(key, hasEntry, now, at) == Prune.skip <==> StatusLine.PruneOf(key, hasEntry, now, at) == StatusLine.Skip
  ensures pruneOf(key, hasEntry, now, at) == Prune.delete <==> StatusLine.PruneOf(key, hasEntry, now, at) == StatusLine.Delete
  ensures pruneOf(key, hasEntry, now, at) == Prune.kept <==> StatusLine.PruneOf(key, hasEntry, now, at) == StatusLine.Kept
{
}

lemma UsageCommandMatchesModel(args: string)
  ensures usageCommand(args) == UsageAnswer.help <==> StatusLine.UsageCommand(args) == StatusLine.UsageHelp
  ensures usageCommand(args) == UsageAnswer.reading <==> StatusLine.UsageCommand(args) == StatusLine.UsageReading
{
}
