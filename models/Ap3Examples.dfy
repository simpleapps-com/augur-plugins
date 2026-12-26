// Generated from AP-3.md's examples by Spec-proven; do not edit.
include "Ap3.dfy"

module AP3Examples {
  import M = AP3

  lemma R1Good1()
    ensures M.R1(fields := ["name", "displayName", "description", "version", "author", "homepage", "repository", "license", "keywords"])
  { M.R1Steps(); }

  lemma R1Broken1()
    ensures !M.R1(fields := ["name", "description", "version"])
  { M.R1Steps(); }

  lemma R1Broken2()
    ensures !M.R1(fields := [])
  { M.R1Steps(); }

  lemma R2Good1()
    ensures M.R2(name := "augur-api", folder := "augur-api")
  {}

  lemma R2Broken1()
    ensures !M.R2(name := "augur-apis", folder := "augur-api")
  {}

  lemma R2Broken2()
    ensures !M.R2(name := "", folder := "augur-api")
  {}

  lemma R3Good1()
    ensures M.R3(version := "2026.12.4")
  {}

  lemma R3Good2()
    ensures M.R3(version := "2026.1.1")
  {}

  lemma R3Broken1()
    ensures !M.R3(version := "2026.13.1")
  {}

  lemma R3Broken2()
    ensures !M.R3(version := "1.0.0")
  {}

  lemma R3Broken3()
    ensures !M.R3(version := "")
  {}

  lemma R4Good1()
    ensures M.R4(author := "SimpleApps", homepage := "https://www.simpleapps.com", repository := "https://github.com/simpleapps-com/augur-plugins", license := "MIT")
  {}

  lemma R4Broken1()
    ensures !M.R4(author := "SimpleApps", homepage := "https://www.simpleapps.com", repository := "https://github.com/simpleapps-com/augur-plugins", license := "Apache-2.0")
  {}

  lemma R5Good1()
    ensures M.R5(fields := ["name", "version"])
  {}

  lemma R5Good2()
    ensures M.R5(fields := [])
  {}

  lemma R5Broken1()
    ensures !M.R5(fields := ["name", "privacyPolicyUrl"])
  {}

  lemma R6Good1()
    ensures M.R6(commands := "absent")
  {}

  lemma R6Good2()
    ensures M.R6(commands := "text")
  {}

  lemma R6Good3()
    ensures M.R6(commands := "texts")
  {}

  lemma R6Broken1()
    ensures !M.R6(commands := "other")
  {}

  lemma R7Good1()
    ensures M.R7(files := ["README.md", "scripts", "skills"])
  {}

  lemma R7Broken1()
    ensures !M.R7(files := ["README.md", "bin", "skills"])
  {}

  lemma R8Good1()
    ensures M.R8(files := ["README.md", "skills"])
  {}

  lemma R8Broken1()
    ensures !M.R8(files := ["skills"])
  {}

  lemma R9Good1()
    ensures M.R9(tags := ["claude-code-only"], description := "Claude Code only. Two status lines.")
  { M.R9Steps(); }

  lemma R9Good2()
    ensures M.R9(tags := ["erp"], description := "Ask questions.")
  { M.R9Steps(); }

  lemma R9Broken1()
    ensures !M.R9(tags := ["claude-code-only"], description := "Two status lines.")
  { M.R9Steps(); }

  lemma R9Broken2()
    ensures !M.R9(tags := [], description := "Claude Code only. Two status lines.")
  { M.R9Steps(); }

  lemma R9Broken3()
    ensures !M.R9(tags := ["claude-code-only"], description := "")
  { M.R9Steps(); }

  lemma R10Good1()
    ensures M.R10(tags := ["claude-code-only"], bold := ["Claude Code only."])
  {}

  lemma R10Good2()
    ensures M.R10(tags := [], bold := [])
  {}

  lemma R10Broken1()
    ensures !M.R10(tags := ["claude-code-only"], bold := ["Install"])
  {}

  lemma R11Good1()
    ensures M.R11(tags := ["claude-code-only"], files := ["README.md", "hooks"])
  {}

  lemma R11Good2()
    ensures M.R11(tags := ["erp"], files := ["skills", "commands", ".mcp.json"])
  {}

  lemma R11Broken1()
    ensures !M.R11(tags := ["claude-code-only"], files := ["README.md", "hooks", "skills"])
  {}

  lemma R11Broken2()
    ensures !M.R11(tags := ["claude-code-only"], files := ["commands"])
  {}

  lemma R11Broken3()
    ensures !M.R11(tags := ["claude-code-only"], files := [".mcp.json"])
  {}

  lemma R12Good1()
    ensures M.R12(tags := ["erp"], files := ["README.md", "hooks", "skills"])
  { M.R12Steps(); }

  lemma R12Good2()
    ensures M.R12(tags := [], files := [".mcp.json"])
  { M.R12Steps(); }

  lemma R12Good3()
    ensures M.R12(tags := ["claude-code-only"], files := ["hooks"])
  { M.R12Steps(); }

  lemma R12Broken1()
    ensures !M.R12(tags := ["erp"], files := ["README.md", "hooks"])
  { M.R12Steps(); }

  lemma R12Broken2()
    ensures !M.R12(tags := [], files := [])
  { M.R12Steps(); }

  lemma R13Good1()
    ensures M.R13(fields := ["name", "version"])
  {}

  lemma R13Good2()
    ensures M.R13(fields := [])
  {}

  lemma R13Broken1()
    ensures !M.R13(fields := ["name", "version", "mcpServers"])
  {}

  lemma R13Broken2()
    ensures !M.R13(fields := ["hooks"])
  {}

  lemma R13Broken3()
    ensures !M.R13(fields := ["lspServers"])
  {}

  lemma R14Good1()
    ensures M.R14(fields := ["type", "url", "title", "description"], description := "Customer orders for SimpleApps staff.")
  { M.R14Steps(); }

  lemma R14Broken1()
    ensures !M.R14(fields := ["type", "url", "title", "description", "headers"], description := "Customer orders for SimpleApps staff.")
  { M.R14Steps(); }

  lemma R14Broken2()
    ensures !M.R14(fields := ["type", "url", "title", "description"], description := "")
  { M.R14Steps(); }

  lemma R14Broken3()
    ensures !M.R14(fields := ["type", "url"], description := "A service.")
  { M.R14Steps(); }

  lemma R15Good1()
    ensures M.R15(transport := "http")
  {}

  lemma R15Broken1()
    ensures !M.R15(transport := "sse")
  {}

  lemma R15Broken2()
    ensures !M.R15(transport := "")
  {}

  lemma R16Good1()
    ensures M.R16(url := "https://api.augur-mcp.com/mcp", hosts := [])
  { M.R16Steps(); }

  lemma R16Good2()
    ensures M.R16(url := "https://mcp.vendor.example/v2/mcp", hosts := ["mcp.vendor.example"])
  { M.R16Steps(); }

  lemma R16Broken1()
    ensures !M.R16(url := "https://mcp.vendor.example.lookalike.example/mcp", hosts := ["mcp.vendor.example"])
  { M.R16Steps(); }

  lemma R16Broken2()
    ensures !M.R16(url := "https://mcp.vendor.example/mcp", hosts := [])
  { M.R16Steps(); }

  lemma R16Broken3()
    ensures !M.R16(url := "http://api.augur-mcp.com/mcp", hosts := [])
  { M.R16Steps(); }

  lemma R16Broken4()
    ensures !M.R16(url := "https://augur-mcp.com/mcp", hosts := [])
  { M.R16Steps(); }

  lemma R16Broken5()
    ensures !M.R16(url := "https://.augur-mcp.com/mcp", hosts := [])
  { M.R16Steps(); }

  lemma R16Broken6()
    ensures !M.R16(url := "https://api.augur-mcp.com/${user_config.site}", hosts := [])
  { M.R16Steps(); }

  lemma R16Broken7()
    ensures !M.R16(url := "", hosts := [])
  { M.R16Steps(); }

  lemma R17Good1()
    ensures M.R17(key := "Augur API", title := "Augur API")
  {}

  lemma R17Broken1()
    ensures !M.R17(key := "Augur API", title := "Augur")
  {}

  lemma R18Good1()
    ensures M.R18(urls := ["https://api.augur-mcp.com/mcp"], links := ["https://api.augur-mcp.com/mcp", "https://www.simpleapps.com/privacy"], privacy := ["https://www.simpleapps.com/privacy"])
  { M.R18Steps(); }

  lemma R18Broken1()
    ensures !M.R18(urls := ["https://api.augur-mcp.com/mcp"], links := ["https://www.simpleapps.com/privacy"], privacy := ["https://www.simpleapps.com/privacy"])
  { M.R18Steps(); }

  lemma R18Broken2()
    ensures !M.R18(urls := ["https://api.augur-mcp.com/mcp"], links := ["https://api.augur-mcp.com/mcp", "https://www.simpleapps.com/privacy"], privacy := [])
  { M.R18Steps(); }

  lemma R19Good1()
    ensures M.R19(hooks := "absent", modules := "list")
  {}

  lemma R19Good2()
    ensures M.R19(hooks := "object", modules := "absent")
  {}

  lemma R19Broken1()
    ensures !M.R19(hooks := "absent", modules := "absent")
  {}

  lemma R19Broken2()
    ensures !M.R19(hooks := "list", modules := "object")
  {}

  lemma R20Good1()
    ensures M.R20(named := ["scripts/worktree.ts"], files := ["README.md", "scripts/worktree.ts"])
  { M.R20Steps(); }

  lemma R20Good2()
    ensures M.R20(named := [], files := [])
  { M.R20Steps(); }

  lemma R20Broken1()
    ensures !M.R20(named := ["scripts/worktrees.ts"], files := ["README.md", "scripts/worktree.ts"])
  { M.R20Steps(); }

  lemma R21Good1()
    ensures M.R21(command := "example-server")
  { M.R21Steps(); }

  lemma R21Good2()
    ensures M.R21(command := "/opt/my tools/example-server")
  { M.R21Steps(); }

  lemma R21Broken1()
    ensures !M.R21(command := "example-server --stdio")
  { M.R21Steps(); }

  lemma R21Broken2()
    ensures !M.R21(command := "")
  { M.R21Steps(); }

  lemma R22Good1()
    ensures M.R22(extensions := [".php"])
  { M.R22Steps(); }

  lemma R22Broken1()
    ensures !M.R22(extensions := ["php"])
  { M.R22Steps(); }

  lemma R22Broken2()
    ensures !M.R22(extensions := [])
  { M.R22Steps(); }

  lemma R22Broken3()
    ensures !M.R22(extensions := [".php", ""])
  { M.R22Steps(); }

  lemma R23Good1()
    ensures M.R23(keys := ["example-server", "command", "settings"])
  {}

  lemma R23Broken1()
    ensures !M.R23(keys := ["example-server", "command", "licenceKey"])
  {}

  lemma R23Broken2()
    ensures !M.R23(keys := ["licenseKey"])
  {}

  lemma R24Good1()
    ensures M.R24(files := ["icon.png", "plugin.json"])
  {}

  lemma R24Broken1()
    ensures !M.R24(files := ["plugin.json"])
  {}
}
