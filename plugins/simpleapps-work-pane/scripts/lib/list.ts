// Write work/LIST.md and work/list.json: every Basecamp todo assigned to you and every open issue
// in a watched repo. LIST.md is two tables (Site, BC, Title and Repo, Issue, Title), to pick what
// to work on (GH #41); list.json is the same list in groups, for the Work pane's List view (GH #47).
// Both are written from one list, so they never disagree. Both also carry the open feedback
// reports per site that Sync counted (GH #76), or the last counts when this run was given none.
import { existsSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";

import type { FeedbackSite } from "../work-rules.ts";
import {
  decimalValue,
  feedbackOrder,
  feedbackSource,
  feedbackTotal,
  isListed,
  issueOrder,
  lower,
  numberText,
  openSites,
  parseGithubId,
  shortRef,
  siteOf,
  startsGroup,
  tableCell,
  todoOrder,
} from "../work-rules.ts";
import type { FeedbackReport } from "./feedback.ts";
import { readReports } from "./feedback.ts";
import type { Data } from "./frontmatter.ts";
import { repoOf } from "./follow.ts";
import {
  LIST_FILE,
  LIST_JSON,
  list,
  listHubs,
  listWorkFiles,
  loadWorkFile,
  text,
  workOrg,
} from "./tree.ts";

/** Whether an open item belongs on the list. */
function listed(data: Data, me: Set<string>, watched: Set<string>, org: string): boolean {
  const assigned = list(data.assignees).some((person) => me.has(person));
  const repo = lower(repoOf(text(data.id), org));
  return isListed(
    data.source === "basecamp",
    assigned,
    data.kind === "issue",
    repo !== "" && watched.has(repo),
  );
}

/** One item: its link label (`BC<n>`, `<repo>#<n>`, what the pane copies), its page, its title. */
interface ListRow {
  ref: string;
  url: string;
  title: string;
}

/** Rows next to each other with one key: a todo's site, or an issue's repo. */
interface ListGroup {
  key: string;
  rows: ListRow[];
}

/** The open feedback reports Sync counted: when, how many, and the sites with any. */
interface FeedbackList {
  at: string;
  total: number;
  sites: FeedbackSite[];
}

/** work/list.json: the list in LIST.md's order, Basecamp todos by site and issues by repo, and
    the feedback counts when any were ever read. */
interface WorkList {
  basecamp: ListGroup[];
  github: ListGroup[];
  feedback?: FeedbackList;
}

/** The open feedback counts Sync read: when, and each site read in full. */
export interface FeedbackCounts {
  at: string;
  sites: FeedbackSite[];
}

/** What `work refresh --feedback` was given: the counts, and every report Sync read on the sites
    it read in full (GH #91). */
export interface FeedbackRead extends FeedbackCounts {
  reports: FeedbackReport[];
}

const isCount = (value: unknown): value is number =>
  typeof value === "number" && Number.isInteger(value) && value >= 0;

/** The courier file the pane writes (`{at, sites: [{siteId, count}], skipped, reports}`); an
    entry without a string site id and a whole count is dropped, and so is a report `readReports`
    cannot read. */
export function readFeedback(path: string): FeedbackRead {
  const value = JSON.parse(readFileSync(path, "utf8")) as {
    at?: unknown;
    sites?: unknown;
    reports?: unknown;
  } | null;
  const entries = Array.isArray(value?.sites) ? (value.sites as unknown[]) : [];
  const sites = entries.flatMap((entry) => {
    const { siteId, count } = (entry ?? {}) as { siteId?: unknown; count?: unknown };
    return typeof siteId === "string" && isCount(count) ? [{ site: siteId, count }] : [];
  });
  const at = typeof value?.at === "string" ? value.at : "";
  return { at, sites, reports: readReports(value?.reports) };
}

/** The feedback counts the last run wrote to work/list.json; undefined when there are none. */
function lastFeedback(root: string): FeedbackList | undefined {
  const file = join(root, LIST_JSON);
  if (!existsSync(file)) return undefined;
  let feedback: Partial<FeedbackList> | undefined;
  try {
    feedback = (JSON.parse(readFileSync(file, "utf8")) as { feedback?: Partial<FeedbackList> })
      ?.feedback;
  } catch {
    return undefined;
  }
  if (typeof feedback?.at !== "string" || !isCount(feedback.total)) return undefined;
  if (!Array.isArray(feedback.sites)) return undefined;
  const sites = feedback.sites.filter(
    (site) => typeof site?.site === "string" && isCount(site.count),
  );
  return { at: feedback.at, total: feedback.total, sites };
}

/** The counts to write: the ones read now, as rows (open sites only, most first, then by site
    id) and their total; else the last ones written; else none (proved `feedbackSource`). */
function feedbackList(root: string, read: FeedbackCounts | undefined): FeedbackList | undefined {
  const last = lastFeedback(root);
  const source = feedbackSource(read !== undefined, last !== undefined);
  if (source === "kept") return last;
  if (source === "absent" || read === undefined) return undefined;
  const sites = openSites(read.sites).sort((a, b) =>
    feedbackOrder(a.count, b.count, a.site, b.site),
  );
  return { at: read.at, total: feedbackTotal(sites), sites };
}

/** Ordered rows in groups: a new group where the key changes (proved `startsGroup`). */
function grouped(keyed: { key: string; row: ListRow }[]): ListGroup[] {
  const groups: ListGroup[] = [];
  let group: ListGroup = { key: "", rows: [] };
  keyed.forEach(({ key, row }, k) => {
    if (startsGroup(k === 0, group.key, key)) {
      group = { key, rows: [] };
      groups.push(group);
    }
    group.rows.push(row);
  });
  return groups;
}

/** The list, given who you are and the watched repos (as written: none lists Basecamp only). */
function buildGroups(root: string, me: string[], watchRepos: string[]): WorkList {
  const org = workOrg(root);
  const meSet = new Set(me);
  const watched = new Set(watchRepos.map(lower));
  const sites = new Map(
    listHubs(root).map((hub) => [
      text(hub.data.id),
      siteOf(list(hub.data.sites), text(hub.data.id)),
    ]),
  );
  const items = listWorkFiles(root)
    .map(loadWorkFile)
    .map((doc) => doc.data)
    .filter((data) => data.type === "item" && data.status === "open")
    .filter((data) => listed(data, meSet, watched, org));
  const row = (data: Data): ListRow => ({
    ref: shortRef(text(data.id), org),
    url: text(data.url),
    title: text(data.title),
  });
  // A hub with no README has no sites: its id is the Site
  const siteFor = (data: Data) => sites.get(text(data.hub)) ?? siteOf([], text(data.hub));
  const basecamp = items
    .filter((data) => data.source === "basecamp")
    .map((data) => ({ key: siteFor(data), data }))
    .sort((a, b) => todoOrder(a.key, b.key, text(a.data.updated), text(b.data.updated)))
    .map(({ key, data }) => ({ key, row: row(data) }));
  // By repo, then issue number; every listed issue's id parses (`listed` keeps only watched repos),
  // its number read with leading zeros dropped (proved numberText, decimalValue)
  const issueNumber = (digits: string) => decimalValue(numberText(digits));
  const github = items
    .filter((data) => data.source !== "basecamp")
    .map((data) => ({ id: parseGithubId(text(data.id), org), data }))
    .sort((a, b) =>
      issueOrder(a.id.repo, b.id.repo, issueNumber(a.id.digits), issueNumber(b.id.digits)),
    )
    .map(({ id, data }) => ({ key: id.repo, row: row(data) }));
  return { basecamp: grouped(basecamp), github: grouped(github) };
}

/** One part of LIST.md: a heading, then one table, a row per item with its group's key first;
    nothing when empty. */
function table(title: string, header: string, groups: ListGroup[]): string[] {
  const rows = groups.flatMap((group) => group.rows.map((row) => ({ first: group.key, ...row })));
  if (!rows.length) return [];
  return [
    `## ${title} (${rows.length})`,
    "",
    header,
    "| --- | --- | --- |",
    ...rows.map(
      (row) =>
        `| ${tableCell(row.first)} | [${tableCell(row.ref)}](${row.url}) | ${tableCell(row.title)} |`,
    ),
    "",
  ];
}

const count = (groups: ListGroup[]) => groups.reduce((n, group) => n + group.rows.length, 0);

/** LIST.md's feedback part: a heading with the total and the read time, then a row per site
    with an open report; nothing when no counts were ever read. */
function feedbackTable(feedback: FeedbackList | undefined): string[] {
  if (feedback === undefined) return [];
  const heading = `## Open feedback reports (${feedback.total}), read ${tableCell(feedback.at)}`;
  if (!feedback.sites.length) return [heading, "", "No open feedback reports.", ""];
  return [
    heading,
    "",
    "| Site | Open |",
    "| --- | --- |",
    ...feedback.sites.map((site) => `| ${tableCell(site.site)} | ${site.count} |`),
    "",
  ];
}

/** LIST.md's text for the list, given today's date (YYYY-MM-DD). */
function listMarkdown(work: WorkList, today: string): string {
  return [
    "# Work list",
    "",
    `Generated by \`work summary\` on ${today}: Basecamp todos assigned to you, then open issues in \`watch_repos\`. ${count(work.basecamp) + count(work.github)} items.`,
    "",
    ...table("Basecamp todos", "| Site | BC | Title |", work.basecamp),
    ...table("GitHub issues", "| Repo | Issue | Title |", work.github),
    ...feedbackTable(work.feedback),
  ].join("\n");
}

/** Write work/LIST.md and work/list.json from one list; `feedback` is what Sync counted, when
    it read any this run. */
export function writeList(
  root: string,
  today: string,
  me: string[],
  watchRepos: string[],
  feedback?: FeedbackCounts,
): void {
  const groups = buildGroups(root, me, watchRepos);
  const counts = feedbackList(root, feedback);
  const work: WorkList = counts === undefined ? groups : { ...groups, feedback: counts };
  writeFileSync(join(root, LIST_FILE), listMarkdown(work, today));
  writeFileSync(join(root, LIST_JSON), `${JSON.stringify(work, null, 2)}\n`);
}
