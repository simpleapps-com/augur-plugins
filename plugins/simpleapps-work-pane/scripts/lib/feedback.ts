// Feedback reports (read by the Work pane through the Augur API connector, handed over in the
// courier file) as items in the hub that lists their site (GH #91). Each decision is a proved
// rule in ../work-rules.ts; this file only reads, writes and removes files.
import { mkdirSync, renameSync, rmSync, writeFileSync } from "node:fs";
import { basename, dirname, join } from "node:path";

import {
  feedbackId,
  feedbackPrefix,
  feedbackStatus,
  feedbackTitle,
  importStep,
  isGoneReport,
  matchesFormat,
  orUnknown,
  reportCheck,
  reviewOf,
  siteHub,
  whenOf,
} from "../work-rules.ts";
import { serializeYaml } from "./frontmatter.ts";
import { writeIfChanged } from "./github.ts";
import type { Doc } from "./tree.ts";
import { listHubs, listWorkFiles, loadWorkFile, text } from "./tree.ts";

/** One feedback report, as the pane read it from agrInt's or agrSite's list on a site. */
export interface FeedbackReport {
  list: "agrInt" | "agrSite";
  siteId: string;
  uid: string;
  kind: string;
  question: string;
  coordinates: string;
  attempt: string;
  problem: string;
  suggestion: string;
  reviewCd: number;
  callerId: string;
  created: string;
  updated: string;
}

const str = (value: unknown): string => (typeof value === "string" ? value : "");

/** The courier file's reports; one without a list, a site id or a whole feedbackUid is dropped. */
export function readReports(value: unknown): FeedbackReport[] {
  const entries: unknown[] = Array.isArray(value) ? value : [];
  return entries.flatMap((entry) => {
    const r = (entry ?? {}) as Record<string, unknown>;
    const uid = typeof r.feedbackUid === "number" ? String(r.feedbackUid) : str(r.feedbackUid);
    if (r.list !== "agrInt" && r.list !== "agrSite") return [];
    if (typeof r.siteId !== "string" || !matchesFormat("digits", uid)) return [];
    return [
      {
        list: r.list,
        siteId: r.siteId,
        uid,
        kind: str(r.kind),
        question: str(r.question),
        coordinates: str(r.coordinates),
        attempt: str(r.attempt),
        problem: str(r.problem),
        suggestion: str(r.suggestion),
        reviewCd: typeof r.reviewCd === "number" ? r.reviewCd : 0,
        callerId: typeof r.callerId === "number" ? String(r.callerId) : str(r.callerId),
        created: str(r.dateCreated),
        updated: str(r.dateLastModified),
      },
    ];
  });
}

/** The report's fields as Markdown: the ones it has, each under its own heading. */
function reportBody(r: FeedbackReport, title: string): string {
  const parts: [string, string][] = [
    ["Question", r.question],
    ["Coordinates", r.coordinates],
    ["Attempt", r.attempt],
    ["Problem", r.problem],
    ["Suggestion", r.suggestion],
  ];
  const sections = parts
    .filter(([, value]) => value !== "")
    .map(([heading, value]) => `## ${heading}\n\n${value}\n`);
  const facts = `Kind: ${r.kind || "unknown"}\nList: ${r.list} on ${r.siteId}\nReview: ${reviewOf(r.reviewCd)}`;
  return `\n# ${title}\n\n${facts}\n\n${sections.join("\n")}`;
}

function reportItem(r: FeedbackReport, id: string, hub: string) {
  const title = feedbackTitle(r.kind, r.question);
  const created = whenOf(r.created);
  const data = {
    id,
    title,
    type: "item",
    source: "augur",
    kind: "feedback",
    ref: `${r.list}:${r.siteId}/feedback/${r.uid}`,
    hub,
    status: feedbackStatus(r.reviewCd),
    review: reviewOf(r.reviewCd),
    list: r.list,
    site: r.siteId,
    author: orUnknown(r.callerId),
    created,
    updated: r.updated === "" ? created : whenOf(r.updated),
  };
  return { data, body: reportBody(r, title) };
}

/** A site's hub, made the way `import-bc` makes a project's: marked auto-created, so `tidy`
    removes it while it holds nothing and nobody has edited it. */
function createSiteHub(root: string, siteId: string): Doc {
  const data = {
    id: siteId,
    title: siteId,
    type: "client",
    status: "active",
    summary: `Auto-created by work import-fb for site ${siteId}. Set title, basecamp_projects and repos`,
    sites: [siteId],
  };
  const file = join(root, "hubs", siteId, "README.md");
  mkdirSync(dirname(file), { recursive: true });
  writeFileSync(file, `---\n${serializeYaml(data, Object.keys(data))}\n---\n\n# ${siteId}\n`);
  return loadWorkFile(file);
}

/** What `import-fb` did: items written, unchanged, moved and removed, hubs created, and the
    reports skipped (by site id, or by item id for a bad date). */
interface ImportResult {
  written: number;
  unchanged: number;
  moved: number;
  removed: number;
  hubsCreated: string[];
  badSites: string[];
  badDates: string[];
}

/** Write one report's item in its hub; a file filed under another hub moves there first, so the
    links set by hand go with it. */
function placeReport(
  r: FeedbackReport,
  id: string,
  hub: Doc,
  prior: string | undefined,
  result: ImportResult,
): void {
  const file = join(dirname(hub.file), "items", `${id}.md`);
  mkdirSync(dirname(file), { recursive: true });
  if (importStep(false, prior !== undefined, prior === file) === "move") {
    renameSync(String(prior), file);
    result.moved++;
  }
  const { data, body } = reportItem(r, id, text(hub.data.id));
  if (writeIfChanged(file, data, body)) result.written++;
  else result.unchanged++;
}

/**
 * Write one item per report in the hub named for its site id, `hubs/<siteId>/` (proved
 * `siteHub`; the site id is the link between everything), created when missing; open and
 * reviewed alike, keeping any `links` set by hand. A report `work validate` would reject (proved
 * `reportCheck`: its site id is not an id, or a date is not a time) is skipped and named, so one
 * bad record never fails the Sync; one with a bad date keeps any item it already has. Then remove
 * the item of each report a site read in full (`readSites`) no longer lists (proved
 * `isGoneReport`); a site not read keeps its items.
 */
export function importFeedback(root: string, reports: FeedbackReport[], readSites: string[]) {
  const hubs = new Map(listHubs(root).map((hub) => [text(hub.data.id), hub]));
  const existing = new Map(listWorkFiles(root).map((file) => [basename(file, ".md"), file]));
  const result: ImportResult = {
    written: 0,
    unchanged: 0,
    moved: 0,
    removed: 0,
    hubsCreated: [],
    badSites: [],
    badDates: [],
  };
  const listed = new Set<string>();
  /** The site's hub, created the first time a report needs it. */
  const hubOf = (hubId: string): Doc => {
    const found = hubs.get(hubId);
    if (found !== undefined) return found;
    const hub = createSiteHub(root, hubId);
    hubs.set(hubId, hub);
    result.hubsCreated.push(hubId);
    return hub;
  };
  for (const r of reports) {
    const check = reportCheck(r.siteId, r.created, r.updated);
    if (check === "site") {
      if (!result.badSites.includes(r.siteId)) result.badSites.push(r.siteId);
      continue;
    }
    const id = feedbackId(r.list === "agrSite", r.siteId, r.uid);
    // Still listed, so an item it already has is kept, not removed as gone
    listed.add(id);
    if (check === "date") result.badDates.push(id);
    else placeReport(r, id, hubOf(siteHub(r.siteId)), existing.get(id), result);
  }
  result.removed = removeGone(root, new Set(readSites), listed);
  return result;
}

/** Remove the item of each report a site read in full no longer lists (proved `isGoneReport`);
    a site not read keeps its items. Returns how many were removed. */
function removeGone(root: string, read: Set<string>, listed: Set<string>): number {
  let removed = 0;
  for (const doc of listWorkFiles(root).map(loadWorkFile)) {
    if (doc.data.source !== "augur") continue;
    const site = text(doc.data.site);
    const id = text(doc.data.id);
    const prefix = feedbackPrefix(doc.data.list === "agrSite", site);
    if (!isGoneReport(id, prefix, read.has(site), listed.has(id))) continue;
    rmSync(doc.file);
    removed++;
  }
  return removed;
}
