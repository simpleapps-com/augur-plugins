// The model of AP-2, "The marketplace" (specs/AP-2.md; GH109 c2). R<n> is rule AP-2-<n>, over the
// facts `scripts/marketplace-facts.ts` reads; its parameters are the keys of the rule's JSON
// examples. Two things are generated from this file (`pnpm run specs`): the examples' lemmas,
// Ap2Examples.dfy, and the JavaScript the checker calls, specs/ap2.cjs.

module AP2 {
  // ---------------------------------------------------------------- the file itself

  predicate R1(fields: seq<string>)
  {
    "name" in fields && "description" in fields && "owner" in fields && "plugins" in fields
  }

  predicate R2(name: string) { name == "augur" }

  predicate R3(fields: seq<string>) { "name" in fields && "email" in fields && "url" in fields }

  const FileFields: seq<string> :=
    ["name", "description", "owner", "plugins", "renames", "forceRemoveDeletedPlugins"]

  predicate R4(fields: seq<string>) { forall f :: f in fields ==> f in FileFields }

  // ---------------------------------------------------------------- an entry

  const EntryFields: seq<string> := ["name", "source", "category", "tags"]

  predicate R5(fields: seq<string>) { forall f :: f in fields ==> f in EntryFields }

  // Wherever else it stands in either list, a version is found.
  lemma AVersionHasNoPlace(fields: seq<string>)
    requires "version" in fields
    ensures !R4(fields) && !R5(fields)
  {
  }

  predicate R6(name: string, source: string) { source == "./plugins/" + name }

  predicate R7(listed: seq<string>, folders: seq<string>)
  {
    (forall p :: p in listed ==> p in folders) && (forall p :: p in folders ==> p in listed)
  }

  // A name on one side only is found, whichever side it is and however long the lists are.
  lemma BothWaysAreFound(p: string, listed: seq<string>, folders: seq<string>)
    requires (p in listed) != (p in folders)
    ensures !R7(listed, folders)
  {
  }

  const Categories: seq<string> :=
    ["automation", "database", "deployment", "design", "development", "monitoring", "productivity", "security"]

  predicate R8(category: string) { category in Categories }

  // ---------------------------------------------------------------- the tag

  // A mod (its code is named under `modules` in hooks/hooks.json) or a language server. Ordinary
  // hooks are neither: Cowork loads them.
  predicate ModOrServer(files: seq<string>, fields: seq<string>, hooks: seq<string>)
  {
    "modules" in hooks || ".lsp.json" in files || "lspServers" in fields
  }

  predicate R9(tags: seq<string>, files: seq<string>, fields: seq<string>, hooks: seq<string>)
  {
    ModOrServer(files, fields, hooks) ==> "claude-code-only" in tags
  }

  // Whatever other tags it has and whatever else it holds, a mod or a language server is found.
  lemma AModOrServerNeedsTheTag(tags: seq<string>, files: seq<string>, fields: seq<string>, hooks: seq<string>)
    requires ModOrServer(files, fields, hooks) && "claude-code-only" !in tags
    ensures !R9(tags, files, fields, hooks)
  {
  }

  // Any other plugin, one with ordinary hooks included, is left to a person: no tag fails it.
  lemma AnyOtherPluginIsForReview(tags: seq<string>, files: seq<string>, fields: seq<string>, hooks: seq<string>)
    requires !ModOrServer(files, fields, hooks)
    ensures R9(tags, files, fields, hooks)
  {
  }

  // ---------------------------------------------------------------- the proof of each rule
  // `R<n>Steps` proves that rule's examples, where the prover needs a step named.

  lemma R4Steps()
    ensures !R4(["name", "description", "owner", "plugins", "version"])
    ensures !R4(["$schema", "name"]) && !R4(["name", "metadata"])
  {
    var version := ["name", "description", "owner", "plugins", "version"];
    assert version[4] == "version" && "version" in version;
    var schema := ["$schema", "name"];
    assert schema[0] == "$schema" && "$schema" in schema && "$schema" !in FileFields;
    var metadata := ["name", "metadata"];
    assert metadata[1] == "metadata" && "metadata" in metadata && "metadata" !in FileFields;
  }

  lemma R5Steps()
    ensures !R5(["name", "source", "description"])
    ensures !R5(["name", "source", "version"]) && !R5(["name", "source", "engines"])
  {
    var description := ["name", "source", "description"];
    assert description[2] == "description" && "description" in description && "description" !in EntryFields;
    var version := ["name", "source", "version"];
    assert version[2] == "version" && "version" in version;
    var engines := ["name", "source", "engines"];
    assert engines[2] == "engines" && "engines" in engines && "engines" !in EntryFields;
  }

  lemma R7Steps()
    ensures !R7(["augur-api"], ["augur-api", "augur-build"])
    ensures !R7(["augur-api", "ghost"], ["augur-api"])
  {
    BothWaysAreFound("augur-build", ["augur-api"], ["augur-api", "augur-build"]) by {
      assert ["augur-api", "augur-build"][1] == "augur-build";
    }
    BothWaysAreFound("ghost", ["augur-api", "ghost"], ["augur-api"]) by {
      assert ["augur-api", "ghost"][1] == "ghost";
    }
  }
}
