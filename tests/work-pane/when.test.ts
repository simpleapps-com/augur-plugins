// How the work scripts show a time (scripts/lib/when.ts): in the person's own zone, from the moment
// the proved whenMs reads, so a report minutes old never shows as hours old. The expected text is
// built from Date's local fields, so the tests hold in any zone the machine is in.
import assert from "node:assert/strict";
import test from "node:test";

import { localDay, localTime } from "../../plugins/simpleapps-work-pane/scripts/lib/when.ts";

const pad = (n: number) => String(n).padStart(2, "0");
const day = (d: Date) => `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;

test("localDay and localTime show a time in the machine's zone; no offset is UTC", () => {
  for (let h = 0; h < 48; h += 5) {
    const ms = Date.UTC(2026, 11, 17, h, 7, 30);
    const iso = new Date(ms).toISOString();
    const d = new Date(ms);
    const shown = `${day(d)} ${pad(d.getHours())}:${pad(d.getMinutes())}`;
    for (const s of [iso, iso.slice(0, 19), iso.slice(0, 19) + "+00:00"]) {
      assert.equal(localDay(s), day(d), s);
      assert.equal(localTime(s), shown, s);
    }
  }
});

test("a date shows as it is; text that is no time shows as it is, cut to a date for a day", () => {
  assert.equal(localDay("2026-12-17"), "2026-12-17");
  assert.equal(localTime("2026-12-17"), "2026-12-17");
  assert.equal(localDay(""), "");
  assert.equal(localDay(null), "");
  assert.equal(localDay(undefined), "");
  assert.equal(localDay("not a time at all"), "not a time");
  assert.equal(localTime("not a time"), "not a time");
});
