// The model of the simpleapps-statusline mod's decisions. Hand-written Dafny, written before the
// code (wiki Proofs). `plugins/simpleapps-statusline/scripts/usage-rules.ts` is proved with
// LemmaScript and linked to it in `models/links/usage-rules.dfy`. The display labels (model,
// account, counts) are not modelled (wiki Proofs, "Not yet proved").

include "Library.dfy"

module StatusLine {
  import U = AugurFormal.Utils
  import F = AugurFormal.Foundation
  import Du = AugurFormal.Durations

  // ---------------------------------------------------------------- the GitHub repo
  // The repo a remote URL names (`/github\.com[:/]([^/]+)\/([^/]+?)(?:\.git)?\/?$/`), the one the
  // bar fetches issue and PR counts for. The regex's match is leftmost: the first "github.com",
  // then ":" or "/", where the rest is an owner (to the next "/", at least one code unit), "/",
  // then a name with no "/", one optional "/" before the end, and ".git" off the name when a code
  // unit is left (the name is lazy). "" when none; a repo found is never "".
  function RepoName(t: string): string
  {
    var u := if |t| > 0 && t[|t| - 1] == '/' then t[..|t| - 1] else t;
    if |u| == 0 || U.IndexOfFrom(u, "/", 0) >= 0 then ""
    else if |u| > 4 && u[|u| - 4..] == ".git" then u[..|u| - 4]
    else u
  }

  function RepoAt(url: string, i: nat): string
  {
    var o := i + 11;
    if !(o <= |url| && url[i..i + 10] == "github.com" && (url[i + 10] == ':' || url[i + 10] == '/')) then ""
    else
      var slash := U.IndexOfFrom(url, "/", o);
      if slash <= o then ""
      else
        var name := RepoName(url[slash + 1..]);
        if name == "" then "" else url[o..slash] + "/" + name
  }

  function RepoFrom(url: string, i: nat): string
    decreases |url| - i
  {
    if i >= |url| then "" else if RepoAt(url, i) != "" then RepoAt(url, i) else RepoFrom(url, i + 1)
  }

  // ---------------------------------------------------------------- when a limit resets
  // A reset time given as a number is seconds since the epoch below 10^12 (the caller multiplies
  // by 1000), else milliseconds.
  predicate IsEpochSeconds(n: real) { n < 1000000000000.0 }

  // How it shows: the time of day when under a day away and on today's local date, else the
  // weekday when under a week away, else the date. The local date is the caller's to read. Both
  // times are whole milliseconds, which JavaScript subtracts exactly.
  datatype ResetForm = TimeOfDay | Weekday | DateOnly

  function ResetFormOf(ms: int, now: int, sameDay: bool): ResetForm
  {
    if ms - now < Du.ToMillis(Du.Days(1)).ms && sameDay then TimeOfDay
    else if ms - now < Du.ToMillis(Du.Days(7)).ms then Weekday
    else DateOnly
  }

  // ---------------------------------------------------------------- how full a limit is
  // A limit's percent, any real number Claude Code reports, shows red at 90 and over, yellow at
  // 75 and over, else plain (the meter green).
  datatype Level = Calm | Warn | High

  function LevelOf(percent: real): Level
  {
    if percent >= 90.0 then High else if percent >= 75.0 then Warn else Calm
  }

  lemma LevelExamples()
    ensures LevelOf(89.99) == Warn && LevelOf(90.0) == High && LevelOf(74.9) == Calm
    ensures LevelOf(75.0) == Warn
  {
  }

  // ---------------------------------------------------------------- pace
  // A limit with a known window (the 5-hour one, and the weekly one: 7 days) also has a pace: the percent it would
  // be at now if used evenly over its window, which opened one window before it resets. Use over
  // the pace is High (red); over 80% of it is Warn (yellow); else Calm (green). At the window's
  // first instant the pace is 0, and no use is Calm. A reset already past or a window not yet
  // open bound the pace to 0..100.
  const WeekMs: real := 604800000.0

  function PaceExpected(resetMs: real, now: real, windowMs: real): real
    requires windowMs > 0.0
  {
    var p := (now - (resetMs - windowMs)) / windowMs * 100.0;
    if p < 0.0 then 0.0 else if p > 100.0 then 100.0 else p
  }

  function PaceLevel(percent: real, resetMs: real, now: real, windowMs: real): Level
    requires windowMs > 0.0
  {
    var expected := PaceExpected(resetMs, now, windowMs);
    if percent > expected then High
    else if percent * 5.0 > expected * 4.0 then Warn
    else Calm
  }

  // The colour shown is the worse of pace and fullness, so a limit near its cap is never green
  // however late in the window.
  function Worse(a: Level, b: Level): Level
  {
    if a == High || b == High then High else if a == Warn || b == Warn then Warn else Calm
  }

  function WindowLevel(percent: real, resetMs: real, now: real, windowMs: real): Level
    requires windowMs > 0.0
  {
    Worse(LevelOf(percent), PaceLevel(percent, resetMs, now, windowMs))
  }

  // The owner's case, 2026-12-18: the week reset Thursday 18:00; Friday 10:00 is 16 hours in,
  // a pace of 9.5%, and 14% used is over it.
  lemma PaceExamples()
    ensures PaceLevel(14.0, 7.0 * 86400000.0, 16.0 * 3600000.0, WeekMs) == High
    ensures PaceLevel(9.0, 7.0 * 86400000.0, 16.0 * 3600000.0, WeekMs) == Warn
    ensures PaceLevel(5.0, 7.0 * 86400000.0, 16.0 * 3600000.0, WeekMs) == Calm
    ensures PaceLevel(0.0, 7.0 * 86400000.0, 0.0, WeekMs) == Calm
    ensures WindowLevel(92.0, 7.0 * 86400000.0, 7.0 * 86400000.0, WeekMs) == High
    ensures WindowLevel(80.0, 7.0 * 86400000.0, 7.0 * 86400000.0, WeekMs) == Warn
  {
  }

  // Over the pace is always red; at most 80% of the pace and under 75% full is always green.
  lemma WindowLevelBounds(percent: real, resetMs: real, now: real, windowMs: real)
    requires windowMs > 0.0 // needed: PaceExpected and WindowLevel require it
    ensures percent > PaceExpected(resetMs, now, windowMs) ==> WindowLevel(percent, resetMs, now, windowMs) == High
    ensures percent * 5.0 <= PaceExpected(resetMs, now, windowMs) * 4.0 && percent < 75.0 ==>
      WindowLevel(percent, resetMs, now, windowMs) == Calm
  {
  }

  // ---------------------------------------------------------------- the meter
  // A meter is 10 cells: the percent to the nearest cell (a half rounds up), at least one for any
  // use above 0, at most all 10; none at 0 or below.
  function MeterFill(percent: real): int
  {
    if percent <= 0.0 then 0
    else
      var cells := ((percent + 5.0) / 10.0).Floor;
      if cells < 1 then 1 else if cells > 10 then 10 else cells
  }

  lemma MeterFillBounds(percent: real)
    ensures 0 <= MeterFill(percent) <= 10
    ensures percent > 0.0 ==> MeterFill(percent) >= 1
    ensures percent >= 95.0 ==> MeterFill(percent) == 10
  {
  }

  // ---------------------------------------------------------------- caches
  // A cached value is used while it is younger than its time to live (login 2 h, account 10 min,
  // counts 5 min); then it is read again, and a failed read falls back to the cached value. Expiry
  // and durations are augur-formal's Foundation.Live and Durations.
  predicate IsFresh(now: int, at: int, ttl: int) { F.Live(at + ttl, now) }

  // The stored counts: one key per repo, `ghCounts:<owner>/<name>`; the old single key `ghCounts`
  // is always dropped. Any other key is not the mod's counts and is never touched.
  const OldCountsKey: string := "ghCounts"
  const CountsPrefix: string := "ghCounts:"
  const CountsKeepMs: int := Du.ToMillis(Du.Days(1)).ms

  datatype Prune = Skip | Delete | Kept

  function PruneOf(key: string, hasEntry: bool, now: int, at: int): Prune
  {
    if key == OldCountsKey then Delete
    else if !(|CountsPrefix| <= |key| && key[..|CountsPrefix|] == CountsPrefix) then Skip
    else if !hasEntry || now - at > CountsKeepMs then Delete
    else Kept
  }

  // Pruning deletes only the mod's own counts: never a key outside them, never a day-fresh entry.
  lemma PruneTouchesOnlyCounts(key: string, hasEntry: bool, now: int, at: int)
    ensures PruneOf(key, hasEntry, now, at) == Delete ==>
      key == OldCountsKey || (|CountsPrefix| <= |key| && key[..|CountsPrefix|] == CountsPrefix)
    ensures key != OldCountsKey && hasEntry && now - at <= CountsKeepMs ==>
      PruneOf(key, hasEntry, now, at) != Delete
  {
  }

  datatype UsageAnswer = UsageHelp | UsageReading

  // What `/plan-usage <args>` answers, `args` trimmed: `help` explains the command (every
  // command answers help, the owner, 2026-11-25); anything else prints the reading, as before.
  function UsageCommand(args: string): UsageAnswer
  {
    if args == "help" then UsageHelp else UsageReading
  }

  lemma UsageCommandUnchanged(args: string)
    ensures UsageCommand("help") == UsageHelp
    ensures args != "help" ==> UsageCommand(args) == UsageReading
  {
  }
}
