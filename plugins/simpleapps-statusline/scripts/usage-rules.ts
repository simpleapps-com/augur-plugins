// The status line mod's proved decisions (model: models/StatusLine.dfy, link:
// models/links/usage-rules.dfy). hooks/register.tsx calls these; it decides nothing itself here.

/** The first "/" in `s` from `i`, or -1. */
function ghSlashFrom(s: string, i: number): number {
  //@ verify
  //@ pure
  //@ type i nat
  let j = i;
  while (j < s.length && s.charCodeAt(j) !== 47) {
    //@ invariant i <= j
    //@ decreases s.length - j
    j = j + 1;
  }
  return j < s.length ? j : -1;
}

/** A repo's name from what follows `owner/`: one trailing "/" off, no other "/", ".git" off when
    a code unit is left; "" when there is no name (model: StatusLine.RepoName). */
function ghNameOf(t: string): string {
  //@ verify
  const u = t.length > 0 && t.charCodeAt(t.length - 1) === 47 ? t.slice(0, t.length - 1) : t;
  if (u.length === 0 || ghSlashFrom(u, 0) >= 0) return "";
  return u.length > 4 && u.slice(u.length - 4, u.length) === ".git" ? u.slice(0, u.length - 4) : u;
}

/** The `owner/name` a remote URL names with "github.com" at `i`, or "" (model:
    StatusLine.RepoAt). */
function ghRepoAt(url: string, i: number): string {
  //@ verify
  //@ type i nat
  const o = i + 11;
  if (o > url.length || url.slice(i, i + 10) !== "github.com") return "";
  if (url.charCodeAt(i + 10) !== 58 && url.charCodeAt(i + 10) !== 47) return "";
  const slash = ghSlashFrom(url, o);
  if (slash <= o) return "";
  const name = ghNameOf(url.slice(slash + 1, url.length));
  return name === "" ? "" : url.slice(o, slash) + "/" + name;
}

/** The first repo named from `i` on, or "". */
function ghRepoFrom(url: string, i: number): string {
  //@ verify
  //@ pure
  //@ type i nat
  //@ requires i <= url.length
  let j = i;
  while (j < url.length && ghRepoAt(url, j) === "") {
    //@ invariant i <= j && j <= url.length
    //@ decreases url.length - j
    j = j + 1;
  }
  return j < url.length ? ghRepoAt(url, j) : "";
}

/** The GitHub repo a remote URL (ssh or https) names, `owner/name`, as the regex
    `/github\.com[:/]([^/]+)\/([^/]+?)(?:\.git)?\/?$/` finds it; "" for any other host
    (model: StatusLine.RepoFrom). */
export function ghRepoOf(url: string): string {
  //@ verify
  return ghRepoFrom(url, 0);
}

/** A reset time given as a number is seconds since the epoch below 10^12, else milliseconds
    (model: StatusLine.IsEpochSeconds). */
export function isEpochSeconds(n: number): boolean {
  //@ verify
  //@ type n real
  return n < 1000000000000;
}

/** How a reset shows: the time of day when under a day away and on today's local date, else the
    weekday when under a week away, else the date (model: StatusLine.ResetFormOf). */
export type ResetForm = "time" | "weekday" | "date";

export function resetForm(ms: number, now: number, sameDay: boolean): ResetForm {
  //@ verify
  //@ type ms real
  //@ type now real
  const days = (ms - now) / 86400000;
  if (days < 1 && sameDay) return "time";
  return days < 7 ? "weekday" : "date";
}

/** What `/plan-usage <args>` answers, `args` trimmed: `help` explains the command; anything else
    prints the reading (model: StatusLine.UsageCommand). */
export type UsageAnswer = "help" | "reading";

export function usageCommand(args: string): UsageAnswer {
  //@ verify
  //@ ensures (args === "help") === (\result === "help")
  return args === "help" ? "help" : "reading";
}

/** How full a limit is: high (red) at 90% and over, warn (yellow) at 75%, else calm
    (model: StatusLine.LevelOf). */
export type Level = "high" | "warn" | "calm";

export function levelOf(percent: number): Level {
  //@ verify
  //@ type percent real
  if (percent >= 90) return "high";
  if (percent >= 75) return "warn";
  return "calm";
}

/** How far a window (5 hours, or the weekly one: 7 days) has run, as a percent: the time since it
    opened, one window before it resets, bounded to 0..100. It is also the limit's pace, the
    percent it would be at now if used evenly (model: StatusLine.PaceExpected). */
export function windowElapsed(resetMs: number, now: number, windowMs: number): number {
  //@ verify
  //@ type resetMs real
  //@ type now real
  //@ type windowMs real
  //@ requires windowMs > 0
  //@ type \result real
  const p = ((now - (resetMs - windowMs)) / windowMs) * 100;
  return p < 0 ? 0 : p > 100 ? 100 : p;
}

/** How a limit with a window stands against its pace (windowElapsed): over the pace high (red),
    over 80% of it warn (yellow), else calm; then the worse of that and levelOf, so a limit near
    its cap is never calm (model: StatusLine.WindowLevel). */
export function windowLevel(
  percent: number,
  resetMs: number,
  now: number,
  windowMs: number,
): Level {
  //@ verify
  //@ type percent real
  //@ type resetMs real
  //@ type now real
  //@ type windowMs real
  //@ requires windowMs > 0
  //@ type expected real
  const expected = windowElapsed(resetMs, now, windowMs);
  const pace: Level = percent > expected ? "high" : percent * 5 > expected * 4 ? "warn" : "calm";
  const full = levelOf(percent);
  if (pace === "high" || full === "high") return "high";
  return pace === "warn" || full === "warn" ? "warn" : "calm";
}

/** A meter's filled cells of 10: the percent to the nearest cell (a half rounds up), at least one
    for any use above 0, at most 10 (model: StatusLine.MeterFill). */
export function meterFill(percent: number): number {
  //@ verify
  //@ type percent real
  if (percent <= 0) return 0;
  const cells = Math.floor((percent + 5) / 10);
  if (cells < 1) return 1;
  return cells > 10 ? 10 : cells;
}

/** A cached value is used while younger than its time to live (model: StatusLine.IsFresh). */
export function isFresh(now: number, at: number, ttl: number): boolean {
  //@ verify
  //@ ensures \result <==> now - at < ttl
  return now - at < ttl;
}

/** What pruning does with one stored key: the old `ghCounts` key goes; a `ghCounts:<repo>` key
    goes when it has no entry or is a day old; any other key is not the mod's and is skipped
    (model: StatusLine.PruneOf). */
export type Prune = "skip" | "delete" | "kept";

export function pruneOf(key: string, hasEntry: boolean, now: number, at: number): Prune {
  //@ verify
  if (key === "ghCounts") return "delete";
  if (key.length < 9 || key.slice(0, 9) !== "ghCounts:") return "skip";
  if (!hasEntry || now - at > 86400000) return "delete";
  return "kept";
}
