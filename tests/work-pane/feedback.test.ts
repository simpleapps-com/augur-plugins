// Feedback reports as hub items (GH #91): each proved rule pinned to the runtime against an
// oracle, then the importer and `work refresh` on a real work/ folder: one item per report, open
// and reviewed, hand-set links kept across Syncs, and gone reports removed only on a site read.
import assert from "node:assert/strict";
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import { after, test } from "node:test";

import { openReports } from "../../plugins/simpleapps-work-pane/scripts/pane-rules.ts";
import type { FeedbackReport } from "../../plugins/simpleapps-work-pane/scripts/lib/feedback.ts";
import { readReports } from "../../plugins/simpleapps-work-pane/scripts/lib/feedback.ts";
import { refreshWork } from "../../plugins/simpleapps-work-pane/scripts/lib/refresh.ts";
import { loadWorkFile, validateWork } from "../../plugins/simpleapps-work-pane/scripts/lib/tree.ts";
import {
  feedbackId,
  feedbackPrefix,
  feedbackStatus,
  feedbackTitle,
  isDateTime,
  isGoneReport,
  isIdText,
  isWhenText,
  linkTargets,
  needsUrl,
  reportCheck,
  reviewOf,
  siteHub,
  whenOf,
  withLinks,
} from "../../plugins/simpleapps-work-pane/scripts/work-rules.ts";

const folders: string[] = [];

after(() => {
  for (const folder of folders) rmSync(folder, { recursive: true, force: true });
});

/** A seeded generator: the same inputs on every run. */
function random(seed: number) {
  let s = seed;
  return () => {
    s = (s * 1103515245 + 12345) % 2147483648;
    return s / 2147483648;
  };
}

const pick = (next: () => number, chars: string, length: number) =>
  Array.from({ length }, () => chars[Math.floor(next() * chars.length)]).join("");

// ---------------------------------------------------------------- the rules

test("feedbackId: list, site and uid, one id per report, an id work validate accepts", () => {
  assert.equal(feedbackPrefix(false, "site-a"), "fb-agrint-site-a-");
  assert.equal(feedbackPrefix(true, "site-a"), "fb-agrsite-site-a-");
  assert.equal(feedbackId(true, "site_b", "12"), "fb-agrsite-site_b-12");
  // A site id holding `-` never names another report's item (model OneItemPerReport)
  const ids = new Set<string>();
  for (const fromSite of [false, true])
    for (const site of ["a", "a-1", "a-1-2", "b"])
      for (const uid of ["1", "2", "12"]) ids.add(feedbackId(fromSite, site, uid));
  assert.equal(ids.size, 2 * 4 * 3);
  assert.ok(isIdText(feedbackId(false, "example-site", "7")));
});

test("siteHub: a report's hub is its site id, or none when the site id is not an id", () => {
  for (const site of ["site-a", "site_b", "irrigation-mart", "a.b"])
    assert.equal(siteHub(site), site);
  for (const site of ["", "Site-A", "-a", "a b", "a/b"]) assert.equal(siteHub(site), "");
  const next = random(23);
  for (let n = 0; n < 5000; n++) {
    const site = pick(next, "aZ0-_./ ", Math.floor(next() * 6));
    assert.equal(siteHub(site), /^[a-z0-9][a-z0-9._-]*$/.test(site) ? site : "");
  }
});

test("reportCheck and needsUrl: only a report validate accepts becomes an item; only reports go without a url", () => {
  assert.equal(reportCheck("site-a", "2025-07-30 15:50:49", ""), "ok");
  assert.equal(reportCheck("site-a", "2025-07-30 15:50:49", "2025-08-01 09:00:00"), "ok");
  assert.equal(reportCheck("site-a", "2025-07-30T15:50:49Z", ""), "ok");
  assert.equal(reportCheck("Bad Site", "", ""), "site");
  assert.equal(reportCheck("site-a", "", ""), "date");
  assert.equal(reportCheck("site-a", "yesterday", ""), "date");
  assert.equal(reportCheck("site-a", "2025-07-30 15:50:49", "later"), "date");
  assert.equal(needsUrl("github"), true);
  assert.equal(needsUrl("basecamp"), true);
  assert.equal(needsUrl("augur"), false);
});

test("reviewOf and feedbackStatus: reviewed and closed for 1185 only", () => {
  for (const [code, review, status] of [
    [704, "new", "open"],
    [1185, "reviewed", "closed"],
    [0, "new", "open"],
    [705, "new", "open"],
  ] as const) {
    assert.equal(reviewOf(code), review);
    assert.equal(feedbackStatus(code), status);
  }
});

test("isGoneReport: only on a site read, only a report no longer listed, only this site's", () => {
  const prefix = feedbackPrefix(false, "a");
  assert.equal(isGoneReport("fb-agrint-a-5", prefix, true, false), true);
  assert.equal(isGoneReport("fb-agrint-a-5", prefix, false, false), false);
  assert.equal(isGoneReport("fb-agrint-a-5", prefix, true, true), false);
  // Another site whose id starts with this one's, another list, not a report
  assert.equal(isGoneReport("fb-agrint-a-1-5", prefix, true, false), false);
  assert.equal(isGoneReport("fb-agrsite-a-5", prefix, true, false), false);
  assert.equal(isGoneReport("bc-todo-5", prefix, true, false), false);
});

test("withLinks: every derived reference and every hand-set link, none twice", () => {
  const next = random(91);
  for (let n = 0; n < 2000; n++) {
    const derived = [
      ...new Set(Array.from({ length: Math.floor(next() * 5) }, () => pick(next, "abc", 2))),
    ];
    const links = Array.from({ length: Math.floor(next() * 5) }, () => pick(next, "abc", 2));
    assert.deepEqual(withLinks(derived, links), [...new Set([...derived, ...links])]);
  }
  assert.deepEqual(withLinks([], ["bc-todo-1"]), ["bc-todo-1"]);
  // A long list, one value over and over: a loop, not a stack frame per link
  assert.deepEqual(
    withLinks(
      ["x"],
      Array.from({ length: 100_000 }, () => "x"),
    ),
    ["x"],
  );
});

test("linkTargets: each hand-set link the text does not give, once, in order; related is the text's then these", () => {
  const next = random(17);
  for (let n = 0; n < 2000; n++) {
    const derived = [
      ...new Set(Array.from({ length: Math.floor(next() * 5) }, () => pick(next, "abc", 2))),
    ];
    const links = Array.from({ length: Math.floor(next() * 5) }, () => pick(next, "abc", 2));
    const targets = linkTargets(derived, links);
    assert.deepEqual(targets, [...new Set(links.filter((link) => !derived.includes(link)))]);
    // The digest and the graph name the same links (model RelatedIsDerivedThenLinkTargets)
    assert.deepEqual(withLinks(derived, links), [...derived, ...targets]);
  }
  assert.deepEqual(linkTargets(["bc-todo-9"], ["bc-todo-9", "gh-atlas-399"]), ["gh-atlas-399"]);
  assert.deepEqual(
    linkTargets(
      ["x"],
      Array.from({ length: 100_000 }, () => "x"),
    ),
    [],
  );
});

const DATE_TIME = /^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}$/;

test("isDateTime and whenOf: the API's mysql-datetime as an item time, against the regex", () => {
  const next = random(7);
  const valid = "2025-07-30 15:50:49";
  let matched = 0;
  const wrong: string[] = [];
  for (let n = 0; n < 20000; n++) {
    // Mostly one-character changes to a valid time, so both sides are reached
    const at = Math.floor(next() * 21);
    const s =
      next() < 0.3
        ? pick(next, "0123456789- :T", Math.floor(next() * 21))
        : valid.slice(0, at) + pick(next, "09 -:T", next() < 0.5 ? 1 : 0) + valid.slice(at + 1);
    if (DATE_TIME.test(s)) matched++;
    if (isDateTime(s) !== DATE_TIME.test(s)) wrong.push(s);
    const expected = DATE_TIME.test(s) ? `${s.replace(" ", "T")}Z` : s;
    if (whenOf(s) !== expected) wrong.push(s);
  }
  assert.deepEqual(wrong, []);
  assert.ok(matched > 100);
  // The API's times are UTC, so the item's time says so: every machine reads the same moment
  assert.equal(whenOf(valid), "2025-07-30T15:50:49Z");
  assert.ok(isWhenText(whenOf(valid)));
  assert.equal(whenOf("2025-07-30T15:50:49Z"), "2025-07-30T15:50:49Z");
});

/** The line ends `oneLine` turns into spaces: LF, CR, and the two Unicode separators. */
const LINE_ENDS = String.fromCharCode(10, 13, 0x2028, 0x2029);

test("feedbackTitle: the question on one line and trimmed, else the kind, else a default", () => {
  const oneLineOracle = (s: string) =>
    [...s].map((c) => (LINE_ENDS.includes(c) ? " " : c)).join("");
  const oracle = (kind: string, question: string) =>
    oneLineOracle(question).trim() || kind || "feedback report";
  const next = random(3);
  for (let n = 0; n < 5000; n++) {
    const kind = pick(next, "ab ", Math.floor(next() * 3));
    const question = pick(next, `ab \t${LINE_ENDS}`, Math.floor(next() * 6));
    assert.equal(feedbackTitle(kind, question), oracle(kind, question));
  }
  assert.equal(feedbackTitle("missing_data", "  where is\nmy data? "), "where is my data?");
  assert.equal(feedbackTitle("missing_data", " \n "), "missing_data");
  assert.equal(feedbackTitle("", ""), "feedback report");
});

test("openReports: the new reports among those read; reviewed ones never count", () => {
  const next = random(11);
  for (let n = 0; n < 2000; n++) {
    const codes = Array.from(
      { length: Math.floor(next() * 8) },
      () => [704, 1185, 705][Math.floor(next() * 3)]!,
    );
    assert.equal(openReports(codes), codes.filter((c) => c === 704).length);
  }
  assert.equal(openReports(Array.from({ length: 100_000 }, () => 704)), 100_000);
});

// ---------------------------------------------------------------- the courier's reports

test("readReports: whole uids with a list and a site, the rest as text or left empty", () => {
  assert.deepEqual(
    readReports([
      {
        list: "agrInt",
        siteId: "site-a",
        feedbackUid: 1,
        kind: "missing_data",
        question: "q",
        reviewCd: 704,
        callerId: 42,
        dateCreated: "2025-07-30 15:50:49",
      },
      { list: "agrSite", siteId: "site-a", feedbackUid: "2", callerId: "7", reviewCd: "1185" },
      { list: "other", siteId: "site-a", feedbackUid: 3 },
      { list: "agrInt", siteId: 4, feedbackUid: 4 },
      { list: "agrInt", siteId: "site-a", feedbackUid: "5a" },
      { list: "agrInt", siteId: "site-a", feedbackUid: 1.5 },
      null,
    ]),
    [
      {
        list: "agrInt",
        siteId: "site-a",
        uid: "1",
        kind: "missing_data",
        question: "q",
        coordinates: "",
        attempt: "",
        problem: "",
        suggestion: "",
        reviewCd: 704,
        callerId: "42",
        created: "2025-07-30 15:50:49",
        updated: "",
      },
      {
        list: "agrSite",
        siteId: "site-a",
        uid: "2",
        kind: "",
        question: "",
        coordinates: "",
        attempt: "",
        problem: "",
        suggestion: "",
        reviewCd: 0,
        callerId: "7",
        created: "",
        updated: "",
      },
    ],
  );
  assert.deepEqual(readReports("x"), []);
  assert.deepEqual(readReports(undefined), []);
});

// ---------------------------------------------------------------- work refresh

const fm = (lines: string[], body = "") => `---\n${lines.join("\n")}\n---\n${body}`;
const INDEX = fm(["id: work", "title: Work", "type: index", "summary: x", "me: [Ann]"]);
const hub = (id: string, sites: string[]) =>
  fm([
    `id: ${id}`,
    `title: ${id}`,
    "type: client",
    "status: active",
    "summary: s",
    `sites: [${sites.join(", ")}]`,
  ]);
const TODO = fm([
  "id: bc-todo-9",
  "title: a todo",
  "type: item",
  "source: basecamp",
  "kind: todo",
  "ref: basecamp:22/todos/9",
  "url: https://x",
  "hub: site-a",
  "status: open",
  "author: Cy",
  "created: 2026-01-01",
  "updated: 2026-01-01",
]);

function tree(files: Record<string, string>): string {
  const root = join(mkdtempSync(join(tmpdir(), "work-feedback-")), "work");
  folders.push(dirname(root));
  for (const [path, body] of Object.entries(files)) {
    mkdirSync(dirname(join(root, path)), { recursive: true });
    writeFileSync(join(root, path), body);
  }
  return root;
}

const report = (over: Partial<FeedbackReport>): FeedbackReport => ({
  list: "agrInt",
  siteId: "site-a",
  uid: "1",
  kind: "missing_data",
  question: "Where are\nthe orders?",
  coordinates: "orders.list",
  attempt: "",
  problem: "No rows came back",
  suggestion: "",
  reviewCd: 704,
  callerId: "42",
  created: "2025-07-30 15:50:49",
  updated: "",
  ...over,
});

const AT = "2026-12-10T10:00:00.000Z";
const refresh = (root: string, reports: FeedbackReport[] | undefined, read = ["site-a"]) =>
  refreshWork(root, {
    today: "2026-12-10",
    api: () => [],
    ...(reports && {
      feedback: { at: AT, sites: read.map((site) => ({ site, count: 0 })), reports },
    }),
  });
const step = (r: ReturnType<typeof refreshWork>) =>
  r.steps.find((s) => s.step === "import-fb")?.detail;

test("refresh writes one item per report in the hub named for its site id, open and reviewed (GH #91 c1)", () => {
  const root = tree({
    "README.md": INDEX,
    "hubs/site-a/README.md": hub("site-a", []),
    "hubs/site-a/items/bc-todo-9.md": TODO,
  });
  const r = refresh(root, [
    report({}),
    report({
      list: "agrSite",
      reviewCd: 1185,
      kind: "",
      question: "",
      updated: "2025-08-01 09:00:00",
    }),
    report({ siteId: "site-b", uid: "5" }),
    report({ siteId: "site-b", uid: "6" }),
    report({ siteId: "Not An Id", uid: "7" }),
    report({ siteId: "Not An Id", uid: "8" }),
  ]);
  assert.equal(r.ok, true, JSON.stringify(r.failed));
  assert.equal(
    step(r),
    "4 written, 0 gone removed; hubs created: site-b; skipped, not a site id: Not An Id",
  );
  // A site with no hub gets one, named for its site id and marked auto-created
  const created = loadWorkFile(join(root, "hubs/site-b/README.md"));
  assert.deepEqual(created.errors, []);
  assert.deepEqual(created.data.sites, ["site-b"]);
  assert.match(String(created.data.summary), /^Auto-created by work import-fb for site site-b\./);
  assert.ok(existsSync(join(root, "hubs/site-b/items/fb-agrint-site-b-5.md")));
  assert.ok(existsSync(join(root, "hubs/site-b/items/fb-agrint-site-b-6.md")));
  const open = loadWorkFile(join(root, "hubs/site-a/items/fb-agrint-site-a-1.md"));
  assert.deepEqual(open.errors, []);
  assert.equal(open.data.title, "Where are the orders?");
  assert.equal(open.data.status, "open");
  assert.equal(open.data.review, "new");
  assert.equal(open.data.source, "augur");
  assert.equal(open.data.kind, "feedback");
  assert.equal(open.data.ref, "agrInt:site-a/feedback/1");
  assert.equal(open.data.created, "2025-07-30T15:50:49Z");
  assert.equal(open.data.updated, "2025-07-30T15:50:49Z");
  assert.equal(open.data.author, "42");
  assert.match(open.body, /Kind: missing_data\nList: agrInt on site-a\nReview: new/);
  assert.match(open.body, /## Coordinates\n\norders\.list\n/);
  assert.doesNotMatch(open.body, /## Attempt/);
  const reviewed = loadWorkFile(join(root, "hubs/site-a/items/fb-agrsite-site-a-1.md"));
  assert.equal(reviewed.data.status, "closed");
  assert.equal(reviewed.data.review, "reviewed");
  assert.equal(reviewed.data.title, "feedback report");
  assert.equal(reviewed.data.updated, "2025-08-01T09:00:00Z");
  assert.match(reviewed.body, /Kind: unknown/);
  // c6: work validate passes with open and reviewed feedback items
  assert.deepEqual(validateWork(root).problems, []);
  // c5: no feedback item on LIST.md's tables
  assert.doesNotMatch(readFileSync(join(root, "LIST.md"), "utf8"), /fb-|Where are/);
  // A refresh given no reports leaves them as they are
  assert.equal(step(refresh(root, undefined)), "not read");
  assert.ok(existsSync(join(root, "hubs/site-a/items/fb-agrint-site-a-1.md")));
});

test("hand-set links survive later Syncs and a review; an item filed elsewhere moves to its site's hub (GH #91 c2, c3)", () => {
  const root = tree({
    "README.md": INDEX,
    "hubs/site-a/README.md": hub("site-a", []),
    "hubs/site-a/items/bc-todo-9.md": TODO,
    "hubs/beta/README.md": hub("beta", ["site-a"]),
  });
  // Filed under another hub first (the hub that listed the site, before GH #91 named hubs for
  // site ids), where the person linked it to the todo and the issue it became: the next Sync
  // moves it to hubs/site-a, links and all
  const elsewhere = join(root, "hubs/beta/items/fb-agrint-site-a-1.md");
  const file = join(root, "hubs/site-a/items/fb-agrint-site-a-1.md");
  refresh(root, [report({})]);
  mkdirSync(dirname(elsewhere), { recursive: true });
  writeFileSync(
    elsewhere,
    readFileSync(file, "utf8")
      .replace("hub: site-a", "hub: beta")
      .replace("\nrelated:", "\nlinks: [bc-todo-9, gh-atlas-399]\nrelated:"),
  );
  rmSync(file);
  const again = refresh(root, [report({})]);
  assert.equal(again.ok, true, JSON.stringify(again.failed));
  assert.equal(step(again), "1 written, 0 gone removed");
  assert.equal(existsSync(elsewhere), false);
  let doc = loadWorkFile(file);
  assert.equal(doc.data.hub, "site-a");
  assert.deepEqual(doc.data.links, ["bc-todo-9", "gh-atlas-399"]);
  assert.deepEqual(doc.data.related, ["bc-todo-9", "gh-atlas-399"]);
  // The links are graph edges too, so the chart draws the report and the todo it became; the
  // issue, not in work/, is an edge in graph.json but no node to draw
  const graph = JSON.parse(readFileSync(join(root, "graph.json"), "utf8")) as {
    edges: { from: string; to: string; kind: string }[];
  };
  assert.deepEqual(
    graph.edges.filter((edge) => edge.from === "fb-agrint-site-a-1"),
    [
      { from: "fb-agrint-site-a-1", to: "bc-todo-9", kind: "mention", author: null, at: null },
      { from: "fb-agrint-site-a-1", to: "gh-atlas-399", kind: "mention", author: null, at: null },
    ],
  );
  assert.equal(again.steps.find((s) => s.step === "chart")?.detail, "2 item(s) drawn");
  // Reviewed on the next Sync: closed, says reviewed, still linked
  refresh(root, [report({ reviewCd: 1185 })]);
  doc = loadWorkFile(file);
  assert.equal(doc.data.status, "closed");
  assert.equal(doc.data.review, "reviewed");
  assert.deepEqual(doc.data.links, ["bc-todo-9", "gh-atlas-399"]);
  assert.deepEqual(doc.data.related, ["bc-todo-9", "gh-atlas-399"]);
  // A later Sync with nothing new writes nothing and keeps the links
  assert.equal(step(refresh(root, [report({ reviewCd: 1185 })])), "0 written, 0 gone removed");
  assert.deepEqual(loadWorkFile(file).data.links, ["bc-todo-9", "gh-atlas-399"]);
});

test("a report a site read no longer lists is removed; a site not read keeps its items", () => {
  const root = tree({
    "README.md": INDEX,
    "hubs/site-a/README.md": hub("site-a", []),
    "hubs/site-a/items/bc-todo-9.md": TODO,
  });
  refresh(
    root,
    [report({}), report({ uid: "2" }), report({ siteId: "site-c", list: "agrSite" })],
    ["site-a", "site-c"],
  );
  // site-a read without report 2; site-c not read this time
  const r = refresh(root, [report({})], ["site-a"]);
  assert.equal(step(r), "0 written, 1 gone removed");
  assert.equal(existsSync(join(root, "hubs/site-a/items/fb-agrint-site-a-2.md")), false);
  assert.ok(existsSync(join(root, "hubs/site-a/items/fb-agrint-site-a-1.md")));
  assert.ok(existsSync(join(root, "hubs/site-c/items/fb-agrsite-site-c-1.md")));
  assert.ok(existsSync(join(root, "hubs/site-a/items/bc-todo-9.md")));
});

test("a report with a bad date is skipped and named, keeps the item it has, and the Sync stays ok", () => {
  const root = tree({
    "README.md": INDEX,
    "hubs/site-a/README.md": hub("site-a", []),
    "hubs/site-a/items/bc-todo-9.md": TODO,
  });
  refresh(root, [report({})]);
  const r = refresh(root, [report({ created: "" }), report({ uid: "2", created: "soon" })]);
  assert.equal(r.ok, true, JSON.stringify(r.failed));
  assert.equal(
    step(r),
    "0 written, 0 gone removed; skipped, bad date: fb-agrint-site-a-1, fb-agrint-site-a-2",
  );
  // Still listed, so its item stays; the new one is not written
  assert.ok(existsSync(join(root, "hubs/site-a/items/fb-agrint-site-a-1.md")));
  assert.equal(existsSync(join(root, "hubs/site-a/items/fb-agrint-site-a-2.md")), false);
});

test("validate wants a url on every item but a feedback report", () => {
  const root = tree({
    "README.md": INDEX,
    "hubs/site-a/README.md": hub("site-a", []),
    "hubs/site-a/items/bc-todo-9.md": TODO.replace("url: https://x\n", ""),
  });
  assert.deepEqual(validateWork(root).problems, [
    'hubs/site-a/items/bc-todo-9.md: "url" is required',
  ]);
});
