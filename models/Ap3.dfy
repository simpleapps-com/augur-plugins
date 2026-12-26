// The model of AP-3, "A plugin" (specs/AP-3.md; GH109 c2). R<n> is rule AP-3-<n>, over the facts
// `scripts/plugin-facts.ts` reads; its parameters are the keys of the rule's JSON examples. Two things are generated from this file
// (`pnpm run specs`): the examples' lemmas, Ap3Examples.dfy, and the JavaScript the checker calls,
// specs/ap3.cjs. Scans are augur-formal's.

include "Library.dfy"

module AP3 {
  import F = AugurFormal.Foundation
  import Scans = AugurFormal.Scans
  import CalVer = AugurFormal.CalVer
  import U = AugurFormal.Utils

  // ---------------------------------------------------------------- plugin.json

  const ManifestFields: seq<string> :=
    ["name", "displayName", "description", "version", "author", "homepage", "repository", "license", "keywords"]

  predicate R1(fields: seq<string>) { forall f :: f in ManifestFields ==> f in fields }

  predicate R2(name: string, folder: string) { name == folder }

  predicate R3(version: string) { CalVer.IsCalVer(version) }

  predicate R4(author: string, homepage: string, repository: string, license: string)
  {
    author == "SimpleApps" &&
    homepage == "https://www.simpleapps.com" &&
    repository == "https://github.com/simpleapps-com/augur-plugins" &&
    license == "MIT"
  }

  predicate R5(fields: seq<string>) { "privacyPolicyUrl" !in fields }

  lemma ThePrivacyFieldIsFound(before: seq<string>, after: seq<string>)
    ensures !R5(before + ["privacyPolicyUrl"] + after)
  {
    assert (before + ["privacyPolicyUrl"] + after)[|before|] == "privacyPolicyUrl";
  }

  predicate R6(commands: string) { commands == "absent" || commands == "text" || commands == "texts" }

  predicate R13(fields: seq<string>)
  {
    "mcpServers" !in fields && "hooks" !in fields && "lspServers" !in fields
  }

  lemma AnInlineConnectorIsFound(before: seq<string>, after: seq<string>)
    ensures !R13(before + ["mcpServers"] + after)
  {
    assert (before + ["mcpServers"] + after)[|before|] == "mcpServers";
  }

  // ---------------------------------------------------------------- the folder

  predicate R7(files: seq<string>) { "bin" !in files }

  lemma ABinFolderIsFound(before: seq<string>, after: seq<string>)
    ensures !R7(before + ["bin"] + after)
  {
    assert (before + ["bin"] + after)[|before|] == "bin";
  }

  predicate R8(files: seq<string>) { "README.md" in files }

  // ---------------------------------------------------------------- Claude Code only

  const Only: string := "Claude Code only."

  predicate Tagged(tags: seq<string>) { "claude-code-only" in tags }

  predicate R9(tags: seq<string>, description: string)
  {
    Tagged(tags) == U.StartsWithAt(description, Only, 0)
  }

  // Whatever the description, exactly one of tagged and untagged is right.
  lemma OneOfTheTwoIsRight(description: string)
    ensures R9(["claude-code-only"], description) != R9([], description)
  {
  }

  predicate R10(tags: seq<string>, bold: seq<string>) { Tagged(tags) ==> Only in bold }

  predicate R11(tags: seq<string>, files: seq<string>)
  {
    Tagged(tags) ==> "skills" !in files && "commands" !in files && ".mcp.json" !in files
  }

  // The parts of a plugin that chat loads.
  predicate R12(tags: seq<string>, files: seq<string>)
  {
    Tagged(tags) || "skills" in files || "commands" in files || ".mcp.json" in files
  }

  lemma APluginWithOnlyHooksIsFound(tags: seq<string>)
    requires !Tagged(tags)
    ensures !R12(tags, ["README.md", "hooks"])
  {
  }

  // No plugin is held to both: tagged ones to stand alone, and the others to have a part for chat.
  lemma TheTwoNeverConflict(tags: seq<string>, files: seq<string>)
    ensures R11(tags, files) || R12(tags, files)
  {
  }

  // ---------------------------------------------------------------- a connector

  const ConnectorFields: seq<string> := ["type", "url", "title", "description"]

  predicate R14(fields: seq<string>, description: string)
  {
    (forall f :: f in ConnectorFields ==> f in fields) &&
    (forall f :: f in fields ==> f in ConnectorFields) &&
    !U.Blank(description)
  }

  lemma AFifthFieldIsFound(field: string, fields: seq<string>, description: string)
    requires field in fields && field !in ConnectorFields
    ensures !R14(fields, description)
  {
  }

  predicate R15(transport: string) { transport == "http" }

  const OurDomain: string := ".augur-mcp.com/"

  predicate LabelCode(c: int) { F.LowerAlphaCode(c) || F.DigitCode(c) || c == 45 }  // a-z, 0-9, -

  // `https://`, one label, then our domain: the label ends where the scan for its characters stops.
  predicate OurAddress(url: string)
  {
    U.StartsWithAt(url, "https://", 0) && |url| >= 8 &&
    var j := Scans.ScanEnd(url, 8, LabelCode);
    j > 8 && U.StartsWithAt(url, OurDomain, j)
  }

  // A vendor's address: its whole host, then `/`, so a longer host that begins the same is not it.
  predicate OnHost(url: string, host: string) { U.StartsWithAt(url, "https://" + host + "/", 0) }

  // `hosts` are the vendors the owner agreed to (specs/vendor-hosts.json).
  predicate R16(url: string, hosts: seq<string>)
  {
    (OurAddress(url) || exists host :: host in hosts && OnHost(url, host)) && !U.IncludesFrom(url, "${", 0)
  }

  lemma ALookalikeIsNotTheVendor(host: string, more: string)
    requires |more| > 0 && more[0] != '/'
    ensures !OnHost("https://" + host + more, host)
  {
    var root := "https://" + host + "/";
    var url := "https://" + host + more;
    assert root[8 + |host|] == '/' && url[8 + |host|] == more[0];
    assert url[0..|root|][8 + |host|] == url[8 + |host|];
  }

  // Our domain further on in the address is not our host.
  lemma OurDomainFurtherOnIsNotOurs()
    ensures !OurAddress("https://evil.example.com/.augur-mcp.com/")
  {
    var w := "https://evil.example.com/.augur-mcp.com/";
    Scans.ScanEndIs(w, 8, 12, LabelCode);
    assert w[12..27] != OurDomain by { assert w[13] != OurDomain[1]; }
  }

  predicate R17(key: string, title: string) { key == title }

  const Policy: string := "https://www.simpleapps.com/privacy"

  predicate R18(urls: seq<string>, links: seq<string>, privacy: seq<string>)
  {
    (forall u :: u in urls ==> u in links) && Policy in privacy
  }

  // ---------------------------------------------------------------- hooks

  predicate R19(hooks: string, modules: string) { hooks == "object" || modules == "list" }

  predicate R20(named: seq<string>, files: seq<string>) { forall f :: f in named ==> f in files }

  lemma AMissingFileIsFound(file: string, named: seq<string>, files: seq<string>)
    requires file in named && file !in files
    ensures !R20(named, files)
  {
  }

  // ---------------------------------------------------------------- a language server

  predicate NonSpace(c: int) { c != 32 }

  predicate R21(command: string)
  {
    |command| > 0 && (command[0] == '/' || Scans.ScanEnd(command, 0, NonSpace) == |command|)
  }

  predicate R22(extensions: seq<string>)
  {
    |extensions| > 0 && forall k :: 0 <= k < |extensions| ==> U.StartsWithAt(extensions[k], ".", 0)
  }

  predicate R23(keys: seq<string>) { "licenceKey" !in keys && "licenseKey" !in keys }

  lemma ALicenseKeyIsFound(before: seq<string>, after: seq<string>)
    ensures !R23(before + ["licenceKey"] + after) && !R23(before + ["licenseKey"] + after)
  {
    assert (before + ["licenceKey"] + after)[|before|] == "licenceKey";
    assert (before + ["licenseKey"] + after)[|before|] == "licenseKey";
  }

  // ---------------------------------------------------------------- the icon

  predicate R24(files: seq<string>) { "icon.png" in files }

  // ---------------------------------------------------------------- the proof of each rule
  // `R<n>Steps` proves that rule's examples, where the prover needs a step named.

  lemma R1Steps()
    ensures !R1(["name", "description", "version"]) && !R1([])
  {
    assert ManifestFields[1] == "displayName" && "displayName" in ManifestFields;
  }

  lemma R9Steps()
    ensures !R9(["claude-code-only"], "Two status lines.")
    ensures !R9([], "Claude Code only. Two status lines.") && !R9(["claude-code-only"], "")
  {
    assert ["claude-code-only"][0] == "claude-code-only";
    assert "Two status lines."[0..|Only|][0] != Only[0];
    assert "Claude Code only. Two status lines."[0..|Only|] == Only;
  }

  lemma R12Steps()
    ensures R12(["erp"], ["README.md", "hooks", "skills"]) && R12([], [".mcp.json"])
    ensures R12(["claude-code-only"], ["hooks"])
    ensures !R12(["erp"], ["README.md", "hooks"]) && !R12([], [])
  {
    assert ["README.md", "hooks", "skills"][2] == "skills" && [".mcp.json"][0] == ".mcp.json";
    assert ["claude-code-only"][0] == "claude-code-only";
    assert "erp"[0] != "claude-code-only"[0];
    APluginWithOnlyHooksIsFound(["erp"]);
  }

  lemma R14Steps()
    ensures !R14(["type", "url", "title", "description", "headers"], "Customer orders for SimpleApps staff.")
    ensures !R14(["type", "url"], "A service.")
    ensures !R14(["type", "url", "title", "description"], "")
  {
    var five := ["type", "url", "title", "description", "headers"];
    assert five[4] == "headers" && "headers" in five && "headers" !in ConnectorFields;
    assert ConnectorFields[2] == "title" && "title" in ConnectorFields && "title" !in ["type", "url"];
  }

  // A text with no `$` has no `${`.
  lemma NoDollar(url: string)
    requires forall k :: 0 <= k < |url| ==> url[k] != '$'
    ensures !U.IncludesFrom(url, "${", 0)
  {
    forall k | 0 <= k <= |url| ensures !U.StartsWithAt(url, "${", k) {
      if k + 2 <= |url| { assert url[k..k + 2][0] == url[k]; }
    }
  }

  lemma R16Steps()
    ensures R16("https://api.augur-mcp.com/mcp", [])
    ensures R16("https://mcp.vendor.example/v2/mcp", ["mcp.vendor.example"])
    ensures !R16("https://mcp.vendor.example.lookalike.example/mcp", ["mcp.vendor.example"])
    ensures !R16("https://mcp.vendor.example/mcp", []) && !R16("http://api.augur-mcp.com/mcp", [])
    ensures !R16("https://augur-mcp.com/mcp", []) && !R16("https://.augur-mcp.com/mcp", [])
    ensures !R16("https://api.augur-mcp.com/${user_config.site}", []) && !R16("", [])
  {
    var ours := "https://api.augur-mcp.com/mcp";
    Scans.ScanEndIs(ours, 8, 11, LabelCode);
    assert ours[0..8] == "https://" && ours[11..26] == OurDomain;
    NoDollar(ours);

    var vendor := "mcp.vendor.example";
    var listed := "https://mcp.vendor.example/v2/mcp";
    var root := "https://" + vendor + "/";
    assert listed[0..|root|] == root;
    assert [vendor][0] == vendor && OnHost(listed, vendor);
    NoDollar(listed);

    var longer := "https://mcp.vendor.example.lookalike.example/mcp";
    assert longer == "https://" + vendor + ".lookalike.example/mcp";
    ALookalikeIsNotTheVendor(vendor, ".lookalike.example/mcp");
    Scans.ScanEndIs(longer, 8, 11, LabelCode);
    assert longer[11..26][1] != OurDomain[1];

    var unlisted := "https://mcp.vendor.example/mcp";
    Scans.ScanEndIs(unlisted, 8, 11, LabelCode);
    assert unlisted[11..26][1] != OurDomain[1];

    var plain := "http://api.augur-mcp.com/mcp";
    assert plain[0..8][4] != "https://"[4];
    var bare := "https://augur-mcp.com/mcp";
    Scans.ScanEndIs(bare, 8, 17, LabelCode);
    var empty := "https://.augur-mcp.com/mcp";
    Scans.ScanEndIs(empty, 8, 8, LabelCode);
    var filled := "https://api.augur-mcp.com/${user_config.site}";
    assert filled[26..28] == "${" && U.StartsWithAt(filled, "${", 26);
  }

  lemma R18Steps()
    ensures !R18(["https://api.augur-mcp.com/mcp"], [Policy], [Policy])
  {
    var url := "https://api.augur-mcp.com/mcp";
    assert [url][0] == url && url in [url];
    assert url[8] != Policy[8];
  }

  lemma R20Steps()
    ensures !R20(["scripts/worktrees.ts"], ["README.md", "scripts/worktree.ts"])
  {
    var file := "scripts/worktrees.ts";
    assert |file| != |"scripts/worktree.ts"| && |file| != |"README.md"|;
    AMissingFileIsFound(file, [file], ["README.md", "scripts/worktree.ts"]) by {
      assert [file][0] == file;
    }
  }

  lemma R21Steps()
    ensures R21("example-server") && R21("/opt/my tools/example-server")
    ensures !R21("example-server --stdio") && !R21("")
  {
    Scans.ScanEndIs("example-server", 0, 14, NonSpace);
    Scans.ScanEndIs("example-server --stdio", 0, 14, NonSpace);
  }

  lemma R22Steps()
    ensures !R22(["php"]) && !R22([]) && !R22([".php", ""])
  {
    assert ["php"][0] == "php" && "php"[0..1][0] != '.';
    assert [".php", ""][1] == "";
  }
}
