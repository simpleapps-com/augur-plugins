// The model of the times in the work scripts' logs (work/sync.log, work/check.log, GH34): when
// the last ok line was written. Hand-written Dafny, written before the code (wiki Proofs).
// `scripts/work-rules.ts` is proved with LemmaScript and linked to it in
// `models/links/work-data-rules.dfy`. Its own module, apart from WorkData, so augur-formal's date
// definitions stay out of WorkData's proofs.
include "Library.dfy"
include "WorkData.dfy"

module WorkLog {
  import W = WorkData
  import T = AugurFormal.Timestamps
  import C = AugurFormal.UtilsClock
  import U = AugurFormal.Utils
  import SH = AugurFormal.UtilsShapes

  // An item's `related` is written in augur-formal's Utils.SortedTexts order, JavaScript's default
  // `sort`, so a Sync that finds the same references writes the same list.

  // A log line's time is the stamp the scripts write, `YYYY-MM-DDTHH:MM:SSZ` (`toISOString` to the
  // second), and nothing else: 20 code units, a real date from 1970 on (augur-formal's
  // `UtilsShapes.DaysIn`), then a space. Its moment, in milliseconds after 1970-01-01T00:00:00Z,
  // is augur-formal's `UtilsClock.DaysFromCivil`; -1 when the line holds no stamp.
  const StampTemplate: string := "dddd-dd-ddTdd:dd:ddZ"

  predicate IsStampShape(s: string)
  {
    |s| == 20 &&
    forall k :: 0 <= k < 20 ==>
      if StampTemplate[k] == 'd' then '0' <= s[k] <= '9' else s[k] == StampTemplate[k]
  }

  // The fields are read with augur-formal's `Timestamps.Four` and `Two`.
  predicate IsLogStamp(s: string)
  {
    IsStampShape(s) &&
    var y := T.Four(s, 0);
    var m := T.Two(s, 5);
    y >= 1970 && 1 <= m <= 12 && 1 <= T.Two(s, 8) <= SH.DaysIn(m, y) &&
    T.Two(s, 11) < 24 && T.Two(s, 14) < 60 && T.Two(s, 17) < 60
  }

  function StampMs(s: string): int
  {
    if !IsLogStamp(s) then -1
    else
      (C.DaysFromCivil(T.Four(s, 0), T.Two(s, 5), T.Two(s, 8)) * T.DaySeconds
        + T.Two(s, 11) * 3600 + T.Two(s, 14) * 60 + T.Two(s, 17)) * 1000
  }

  // A line's time: the stamp before its first space, or -1.
  function LineTime(line: string): int
  {
    if |line| >= 21 && line[20] == ' ' then StampMs(line[..20]) else -1
  }

  // The time of the last line, among the first n, that records a success (WorkData.IsOkLogLine)
  // and holds a stamp; -1 when there is none. A success with no stamp is passed over, as before.
  function LastOkMs(lines: seq<string>, n: nat): int
    requires n <= |lines|
  {
    if n == 0 then -1
    else if W.IsOkLogLine(lines[n - 1]) && LineTime(lines[n - 1]) >= 0 then LineTime(lines[n - 1])
    else LastOkMs(lines, n - 1)
  }

  // ---------------------------------------------------------------- RFC 3339 date-times
  // A time from Basecamp or GitHub: RFC 3339's date-time (5.6) with its offset, `Z` or `±HH:MM`,
  // and an optional fraction, as `Date.parse` reads it: the fraction's first three digits are the
  // milliseconds (more are cut, fewer padded). Upper-case `T` and `Z` only, from 1970 on, the
  // moment not before the epoch; -1 for anything else, as for a text with no offset, whose zone
  // is not known.
  const DateTimeTemplate: string := "dddd-dd-ddTdd:dd:dd"

  predicate IsDateTimeHead(s: string)
  {
    |s| >= 19 &&
    forall k :: 0 <= k < 19 ==>
      if DateTimeTemplate[k] == 'd' then '0' <= s[k] <= '9' else s[k] == DateTimeTemplate[k]
  }

  // Where the offset starts: after the fraction, when there is one (a "." and one digit or more;
  // the run of digits is augur-formal's Timestamps.DigitsEnd).
  function ZoneAt(s: string): int
    requires |s| >= 19
  {
    if |s| > 19 && s[19] == '.' then
      (if T.DigitsEnd(s, 20) > 20 then T.DigitsEnd(s, 20) else -1)
    else 19
  }

  // The fraction's milliseconds: its first three digits, padded. A fraction has a digit, so the
  // offset is never at 20.
  function FractionMs(s: string, z: nat): int
    requires 19 <= z <= |s| && z != 20
  {
    if z == 19 then 0
    else
      (s[20] as int - 48) * 100 +
      (if 21 < z then (s[21] as int - 48) * 10 else 0) +
      (if 22 < z then s[22] as int - 48 else 0)
  }

  // The offset in minutes east of UTC at z, `Z` or `±HH:MM` ending the text; none otherwise.
  predicate IsZone(s: string, z: nat)
  {
    z < |s| &&
    ((s[z] == 'Z' && z + 1 == |s|) ||
     ((s[z] == '+' || s[z] == '-') && z + 6 == |s| && '0' <= s[z + 1] <= '9' && '0' <= s[z + 2] <= '9' &&
      s[z + 3] == ':' && '0' <= s[z + 4] <= '9' && '0' <= s[z + 5] <= '9' &&
      T.Two(s, z + 1) < 24 && T.Two(s, z + 4) < 60))
  }

  function ZoneMinutes(s: string, z: nat): int
    requires IsZone(s, z)
  {
    if s[z] == 'Z' then 0
    else (if s[z] == '+' then 1 else -1) * (T.Two(s, z + 1) * 60 + T.Two(s, z + 4))
  }

  predicate IsDateTimeFields(s: string)
    requires IsDateTimeHead(s)
  {
    var y := T.Four(s, 0);
    var m := T.Two(s, 5);
    y >= 1970 && 1 <= m <= 12 && 1 <= T.Two(s, 8) <= SH.DaysIn(m, y) &&
    T.Two(s, 11) < 24 && T.Two(s, 14) < 60 && T.Two(s, 17) < 60
  }

  function DateTimeMs(s: string): int
  {
    if !IsDateTimeHead(s) || !IsDateTimeFields(s) then -1
    else
      var z := ZoneAt(s);
      if z < 0 || !IsZone(s, z) then -1
      else
        var ms := (C.DaysFromCivil(T.Four(s, 0), T.Two(s, 5), T.Two(s, 8)) * T.DaySeconds
          + T.Two(s, 11) * 3600 + T.Two(s, 14) * 60 + T.Two(s, 17)) * 1000
          + FractionMs(s, z) - ZoneMinutes(s, z) * 60000;
        if ms < 0 then -1 else ms
  }

  lemma DateTimeExamples()
    ensures DateTimeMs("1970-01-01T00:00:00Z") == 0
    ensures DateTimeMs("1970-01-01T00:00:01.5Z") == 1500
    ensures DateTimeMs("1970-01-01T01:00:00+01:00") == 0
    ensures DateTimeMs("1970-01-01T00:00:00-00:30") == 1800000
    ensures DateTimeMs("1970-01-01T00:00:00") == -1
    ensures DateTimeMs("1970-01-01T00:00:00.Z") == -1
  {
    assert IsDateTimeHead("1970-01-01T00:00:00Z");
    assert IsDateTimeHead("1970-01-01T00:00:01.5Z");
    assert T.DigitsEnd("1970-01-01T00:00:01.5Z", 20) == 21;
    assert IsDateTimeHead("1970-01-01T01:00:00+01:00");
    assert IsDateTimeHead("1970-01-01T00:00:00-00:30");
    assert IsDateTimeHead("1970-01-01T00:00:00");
    assert IsDateTimeHead("1970-01-01T00:00:00.Z");
    assert T.DigitsEnd("1970-01-01T00:00:00.Z", 20) == 20;
  }

  // ---------------------------------------------------------------- an item's time
  // The moment of an item's time or a date, for telling ages (WorkData.IsQuiet, IsDueSoon,
  // IsStale): a date (`YYYY-MM-DD`) is its start in UTC, as `Date.parse` reads one; a date-time
  // with an offset is DateTimeMs; one with none is UTC (the owner, 2026-12-17: "It should be
  // UTC"), where `Date.parse` took the machine's zone. -1 for anything else.
  function WhenMs(s: string): int
  {
    if |s| == 10 then DateTimeMs(s + "T00:00:00Z")
    else if DateTimeMs(s) >= 0 then DateTimeMs(s)
    else DateTimeMs(s + "Z")
  }

  lemma WhenMsExamples()
    ensures WhenMs("1970-01-02") == 86400000
    ensures WhenMs("1970-01-01T01:00:00") == 3600000
    ensures WhenMs("1970-01-01T01:00:00Z") == 3600000
    ensures WhenMs("1970-01-01T01:00:00+01:00") == 0
    ensures WhenMs("") == -1
  {
    assert IsDateTimeHead("1970-01-02T00:00:00Z");
    assert IsDateTimeHead("1970-01-01T01:00:00Z");
    assert IsDateTimeHead("1970-01-01T01:00:00");
    assert IsDateTimeHead("1970-01-01T01:00:00+01:00");
    assert "1970-01-02" + "T00:00:00Z" == "1970-01-02T00:00:00Z";
    assert "1970-01-01T01:00:00" + "Z" == "1970-01-01T01:00:00Z";
  }

  // A report's time as Sync writes it (WorkData.WhenOf) reads as UTC: the same moment as the
  // API's text taken as UTC, on every machine.
  lemma ReportTimeIsUtc(s: string)
    requires W.US.SqlDateTimeShape(s)
    ensures WhenMs(W.WhenOf(s)) == WhenMs(s[..10] + "T" + s[11..])
  {
    var w := W.WhenOf(s);
    var bare := s[..10] + "T" + s[11..];
    assert w == bare + "Z";
    assert |w| == 20 && |bare| == 19;
    assert !IsZone(bare, 19);
    if IsDateTimeHead(bare) && IsDateTimeFields(bare) {
      assert ZoneAt(bare) == 19;
    }
  }

  // ---------------------------------------------------------------- a sync's log word
  // A sync logs `failed` when a step failed, `partial` when Basecamp was not read (GH35), else
  // `ok`; only `ok` is a success (WorkData.IsOkLogLine), so a partial sync never keeps work/ fresh.
  function LogWord(failed: bool, partial: bool): string
  {
    if failed then "failed" else if partial then "partial" else "ok"
  }

  lemma OnlyAFullSyncIsOk(failed: bool, partial: bool)
    ensures LogWord(failed, partial) == "ok" <==> !failed && !partial
  {
  }

  // ---------------------------------------------------------------- a connector not loaded
  // The pane's problem text names a connector whose tools are not loaded when it holds the
  // marker `tool not loaded` the pane writes; the check then waits and looks again.
  const NotLoaded: string := "tool not loaded"

  predicate NamesToolNotLoaded(text: string) { U.IncludesFrom(text, NotLoaded, 0) }

  // A stamp is from 1970 on, so a time is never negative: -1 always means none.
  lemma StampMsIsAMomentOrNone(s: string)
    ensures StampMs(s) == -1 || StampMs(s) >= 0
  {
  }

  lemma StampExamples()
    ensures StampMs("1970-01-01T00:00:00Z") == 0
    ensures StampMs("1970-01-02T00:00:01Z") == 86401000
    ensures StampMs("2023-02-29T12:00:00Z") == -1
    ensures StampMs("1969-12-31T23:59:59Z") == -1
  {
    assert IsStampShape("1970-01-01T00:00:00Z");
    assert IsStampShape("1970-01-02T00:00:01Z");
    assert IsStampShape("2023-02-29T12:00:00Z");
    assert IsStampShape("1969-12-31T23:59:59Z");
  }
}
