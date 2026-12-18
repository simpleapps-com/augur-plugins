// How the work scripts show a time: in the person's own zone. Times are stored as they come (UTC
// or with an offset) and read by the proved `whenMs`; only the shown text is local.
import { whenMs } from "../work-rules.ts";

const pad = (n: number) => String(n).padStart(2, "0");

/** The local date of a time, as the person's machine shows it. A date (`YYYY-MM-DD`) is a day on
    the calendar, not a moment, so it shows as it is; text that is no time shows cut to a date. */
export function localDay(when: string | null | undefined): string {
  const text = String(when ?? "");
  const ms = text.length === 10 ? -1 : whenMs(text);
  if (ms < 0) return text.slice(0, 10);
  const d = new Date(ms);
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
}

/** A time as the person's machine shows it, `YYYY-MM-DD HH:MM` in their zone; a date, or text
    that is no time, shows as it is. */
export function localTime(when: string): string {
  const ms = when.length === 10 ? -1 : whenMs(when);
  if (ms < 0) return when;
  const d = new Date(ms);
  return `${localDay(when)} ${pad(d.getHours())}:${pad(d.getMinutes())}`;
}
