// Pins the status line's proved rules (plugins/simpleapps-statusline/scripts/usage-rules.ts) to
// the runtime: the proof says what the Dafny model decides; these say JavaScript decides the same,
// against the code each rule replaced in hooks/register.tsx as the oracle.
import assert from "node:assert/strict";
import { test } from "node:test";

import {
  ghRepoOf,
  isEpochSeconds,
  isFresh,
  levelOf,
  meterFill,
  pruneOf,
  resetForm,
  usageCommand,
  windowLevel,
} from "../../plugins/simpleapps-statusline/scripts/usage-rules.ts";

test("ghRepoOf is the old ghRepo regex on every URL of up to 5 pieces", () => {
  const OLD = /github\.com[:/]([^/]+)\/([^/]+?)(?:\.git)?\/?$/;
  const pieces = ["github.com", ":", "/", ".git", "a", "x.y", "git@"];
  let urls = [""];
  const all = [""];
  for (let n = 0; n < 5; n++) {
    urls = urls.flatMap((u) => pieces.map((p) => u + p));
    all.push(...urls);
  }
  all.push("https://github.com/simpleapps-com/augur-plugins.git", "git@github.com:o/n.git/");
  for (const url of all) {
    const m = OLD.exec(url);
    assert.equal(ghRepoOf(url), m ? `${m[1]}/${m[2]}` : "", url);
  }
});

test("isEpochSeconds and resetForm are the old resetLabel's branches", () => {
  for (const n of [-1, 0, 1.5, 1e9, 999_999_999_999, 999_999_999_999.5, 1e12, 1.7e12])
    assert.equal(isEpochSeconds(n), n < 1e12, String(n));
  const day = 86_400_000;
  for (const delta of [-day, 0, day - 1, day - 0.5, day, day + 1, 7 * day - 1, 7 * day, 30 * day])
    for (const sameDay of [true, false]) {
      const days = delta / day;
      const old = days < 1 && sameDay ? "time" : days < 7 ? "weekday" : "date";
      assert.equal(resetForm(1e12 + delta, 1e12, sameDay), old, `${delta} ${sameDay}`);
    }
});

test("usageCommand: help explains, anything else prints the reading", () => {
  assert.equal(usageCommand("help"), "help");
  for (const args of ["", "Help", "help me", "check", "x"])
    assert.equal(usageCommand(args), "reading");
});

test("levelOf is the old percentColor: red at 90 and over, yellow at 75", () => {
  for (const percent of [-1, 0, 50, 74, 74.9, 75, 89.99, 90, 100, 150]) {
    const old = percent >= 90 ? "high" : percent >= 75 ? "warn" : "calm";
    assert.equal(levelOf(percent), old, String(percent));
  }
});

test("windowLevel: red over the pace, yellow over 80% of it, never better than levelOf", () => {
  const HOUR = 3_600_000;
  const WEEK = 168 * HOUR;
  const reset = 1e12 + WEEK;
  // The week opened at 1e12; 16 hours in, the pace is 9.52%
  const at16h = 1e12 + 16 * HOUR;
  assert.equal(windowLevel(14, reset, at16h, WEEK), "high");
  assert.equal(windowLevel(9, reset, at16h, WEEK), "warn");
  assert.equal(windowLevel(5, reset, at16h, WEEK), "calm");
  // At the window's first instant no use is calm and any use is over the pace
  assert.equal(windowLevel(0, reset, 1e12, WEEK), "calm");
  assert.equal(windowLevel(1, reset, 1e12, WEEK), "high");
  // Late in the week under the pace, but near the cap: levelOf wins
  assert.equal(windowLevel(80, reset, reset - HOUR, WEEK), "warn");
  assert.equal(windowLevel(92, reset, reset - HOUR, WEEK), "high");
  // A reset already past bounds the pace to 100; a window not yet open to 0
  assert.equal(windowLevel(60, reset, reset + WEEK, WEEK), "calm");
  assert.equal(windowLevel(1, reset, 1e12 - WEEK, WEEK), "high");
  // Against the rule stated directly, over a grid of uses and times
  for (let h = 0; h <= 168; h += 4)
    for (let percent = 0; percent <= 100; percent += 2.5) {
      const expected = (h / 168) * 100;
      const pace = percent > expected ? "high" : percent > expected * 0.8 ? "warn" : "calm";
      const full = levelOf(percent);
      const want = [pace, full].includes("high")
        ? "high"
        : [pace, full].includes("warn")
          ? "warn"
          : "calm";
      assert.equal(windowLevel(percent, reset, 1e12 + h * HOUR, WEEK), want, `${h}h ${percent}%`);
    }
});

test("meterFill is the old meter: Math.round of a tenth, at least 1 for any use, at most 10", () => {
  const old = (p: number) => (p <= 0 ? 0 : Math.max(1, Math.min(10, Math.round((p / 100) * 10))));
  for (let i = -100; i <= 15000; i++)
    assert.equal(meterFill(i / 100), old(i / 100), String(i / 100));
  for (const p of [0.001, 4.999, 5, 94.999, 95, 1e9, -1e9])
    assert.equal(meterFill(p), old(p), String(p));
});

test("isFresh is now - at < ttl", () => {
  const cases: [number, number, number][] = [
    [100, 50, 60],
    [100, 40, 60],
    [100, 41, 60],
    [100, 100, 0],
  ];
  for (const [now, at, ttl] of cases) assert.equal(isFresh(now, at, ttl), now - at < ttl);
});

test("pruneOf is the old pruneCounts: only the mod's own counts, a day old or entry-less", () => {
  const DAY = 86_400_000;
  const old = (key: string, hasEntry: boolean, now: number, at: number) => {
    if (key !== "ghCounts" && !key.startsWith("ghCounts:")) return "skip";
    return key === "ghCounts" || !hasEntry || now - at > DAY ? "delete" : "kept";
  };
  const keys = ["ghCounts", "ghCounts:acme/site", "ghCounts:", "ghUser", "ghCount", "xghCounts:a"];
  for (const key of keys)
    for (const hasEntry of [true, false])
      for (const age of [0, DAY, DAY + 1])
        assert.equal(
          pruneOf(key, hasEntry, DAY * 2, DAY * 2 - age),
          old(key, hasEntry, DAY * 2, DAY * 2 - age),
          `${key} ${hasEntry} ${age}`,
        );
});
