// The augur-services skill's openapi-op script: one operation out of an OpenAPI document, with the
// path's shared parameters and its local `$ref`s resolved, and a clear error for every bad input.
import assert from "node:assert/strict";
import { test } from "node:test";

import {
  checkArgs,
  runOpenapiOp,
} from "../../plugins/augur-build/skills/augur-services/scripts/openapi-op-cli.ts";
import {
  decodeToken,
  isArrayIndex,
  isCycle,
  isLocalRef,
  isMethodName,
  isNearPath,
} from "../../plugins/augur-build/skills/augur-services/scripts/openapi-rules.ts";

const DOC = {
  openapi: "3.1.0",
  paths: {
    "/items/{id}": {
      parameters: [{ $ref: "#/components/parameters/Id" }],
      get: {
        responses: { "200": { $ref: "#/components/responses/Item" } },
      },
      post: { requestBody: { $ref: "#/components/requestBodies/Missing" } },
    },
    "/items": { get: { parameters: [{ $ref: "#/components/parameters/Tilde~0Slash~1" }] } },
    "/loop": { get: { responses: { "200": { $ref: "#/components/schemas/Node" } } } },
    "/odd": {
      get: {
        x: [
          { $ref: "#/list/1" },
          { $ref: "#/list/0/deeper" },
          { $ref: "other.json#/a" },
          { $ref: "#/list/01" },
          { $ref: "#/list/" },
          { $ref: "#/list/1e0" },
          { $ref: "#/list/2" },
        ],
      },
    },
  },
  list: ["plain", { found: true }],
  components: {
    parameters: {
      Id: { name: "id", in: "path", required: true, schema: { type: "integer" } },
      "Tilde~Slash/": { name: "q", in: "query" },
    },
    responses: {
      Item: { content: { "application/json": { schema: { $ref: "#/components/schemas/Item" } } } },
    },
    schemas: {
      Item: { type: "object", properties: { itemId: { type: "string", maxLength: 40 } } },
      Node: { type: "object", properties: { next: { $ref: "#/components/schemas/Node" } } },
    },
  },
};

const TEXT = JSON.stringify(DOC);

function run(method: string, path: string, text = TEXT) {
  const result = runOpenapiOp(text, method, path);
  return { code: result.code, body: JSON.parse(result.output) as Record<string, unknown> };
}

test("one operation, with the path's shared parameters and its refs resolved", () => {
  const { code, body } = run("get", "/items/{id}");
  assert.equal(code, 0);
  assert.equal(body.method, "GET");
  assert.equal(body.path, "/items/{id}");
  assert.deepEqual(body.sharedParameters, [DOC.components.parameters.Id]);
  assert.deepEqual(body.operation, {
    responses: {
      "200": {
        content: { "application/json": { schema: DOC.components.schemas.Item } },
      },
    },
  });
});

test("the method is matched without regard to case; a path with no shared parameters gives []", () => {
  const { code, body } = run("GET", "/items");
  assert.equal(code, 0);
  assert.deepEqual(body.sharedParameters, []);
  assert.deepEqual(body.operation, { parameters: [DOC.components.parameters["Tilde~Slash/"]] });
});

test("a ref already being expanded stays a ref, marked as a cycle", () => {
  const { body } = run("get", "/loop");
  assert.deepEqual(body.operation, {
    responses: {
      "200": {
        type: "object",
        properties: { next: { $ref: "#/components/schemas/Node", cycle: true } },
      },
    },
  });
});

test("refs into arrays resolve; refs that lead nowhere, or outside the document, are marked", () => {
  assert.deepEqual(run("post", "/items/{id}").body.operation, {
    requestBody: { $ref: "#/components/requestBodies/Missing", unresolved: true },
  });
  // An array index is RFC 6901's: "01", "" and "1e0" are not indexes (Number read them as 1, 0
  // and 1), and an index past the end leads nowhere.
  assert.deepEqual(run("get", "/odd").body.operation, {
    x: [
      { found: true },
      { $ref: "#/list/0/deeper", unresolved: true },
      { $ref: "other.json#/a", unresolved: true },
      { $ref: "#/list/01", unresolved: true },
      { $ref: "#/list/", unresolved: true },
      { $ref: "#/list/1e0", unresolved: true },
      { $ref: "#/list/2", unresolved: true },
    ],
  });
});

test("decodeToken is the old replaceAll pair on every token of up to 5 of ~, 0, 1, / and a", () => {
  let level = [""];
  const tokens = [""];
  for (let n = 0; n < 5; n++) {
    level = level.flatMap((t) => [..."~01/a"].map((c) => t + c));
    tokens.push(...level);
  }
  for (const t of tokens)
    assert.equal(decodeToken(t), t.replaceAll("~1", "/").replaceAll("~0", "~"), t);
});

test("the other proved rules agree with the code they replaced", () => {
  for (const k of ["0", "1", "9", "10", "123456789012345", "1234567890123456", "", "00", "01"])
    assert.equal(isArrayIndex(k), /^(0|[1-9]\d{0,14})$/.test(k), k);
  for (const k of ["-1", "1e0", " 1", "1.0", "a"]) assert.equal(isArrayIndex(k), false, k);
  for (const m of ["get", "put", "post", "delete", "options", "head", "patch", "trace"])
    assert.equal(isMethodName(m), true, m);
  for (const m of ["GET", "fetch", "", "gets"]) assert.equal(isMethodName(m), false, m);
  for (const [p, q] of [
    ["/items", "/item"],
    ["/item", "/items"],
    ["/a", "/b"],
    ["", "/x"],
    ["/x", ""],
  ])
    assert.equal(
      isNearPath(String(p), String(q)),
      String(p).includes(String(q)) || String(q).includes(String(p)),
    );
  assert.equal(isLocalRef("#/a"), true);
  for (const r of ["#", "/a", "x#/a", ""]) assert.equal(isLocalRef(r), false, r);
  assert.equal(isCycle("b", ["a", "b"]), true);
  assert.equal(isCycle("c", ["a", "b"]), false);
});

test("a missing path names the paths near it; a missing method names the ones there", () => {
  const path = run("get", "/item");
  assert.equal(path.code, 1);
  assert.deepEqual(path.body, { error: "no path /item", near: ["/items/{id}", "/items"] });
  const method = run("delete", "/items/{id}");
  assert.equal(method.code, 1);
  assert.deepEqual(method.body, { error: "no DELETE on /items/{id}", methods: ["GET", "POST"] });
});

test("bad input exits 2: not JSON, not OpenAPI, not an HTTP method", () => {
  assert.deepEqual(run("get", "/items", "{"), {
    code: 2,
    body: { error: "the file is not JSON" },
  });
  for (const text of ["[]", "{}", '{"paths":[]}']) {
    assert.deepEqual(run("get", "/items", text), {
      code: 2,
      body: { error: "no paths: not an OpenAPI document" },
    });
  }
  assert.deepEqual(run("fetch", "/items"), {
    code: 2,
    body: { error: "not an HTTP method: fetch" },
  });
});

test("checkArgs wants exactly a file, a method and a path", () => {
  assert.equal(checkArgs(["openapi.json", "GET", "/items"]), undefined);
  for (const args of [[], ["openapi.json", "GET"], ["a", "b", "c", "d"]]) {
    assert.deepEqual(checkArgs(args), {
      code: 2,
      output: JSON.stringify({
        error: "usage: openapi-op.ts <openapi.json file> <METHOD> <path>",
      }),
    });
  }
});
