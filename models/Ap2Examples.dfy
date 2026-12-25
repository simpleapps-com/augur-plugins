// Generated from AP-2.md's examples by Spec-proven; do not edit.
include "Ap2.dfy"

module AP2Examples {
  import M = AP2

  lemma R1Good1()
    ensures M.R1(fields := ["name", "description", "owner", "plugins"])
  {}

  lemma R1Broken1()
    ensures !M.R1(fields := ["name", "owner", "plugins"])
  {}

  lemma R1Broken2()
    ensures !M.R1(fields := [])
  {}

  lemma R2Good1()
    ensures M.R2(name := "augur")
  {}

  lemma R2Broken1()
    ensures !M.R2(name := "augur-plugins")
  {}

  lemma R2Broken2()
    ensures !M.R2(name := "Augur")
  {}

  lemma R2Broken3()
    ensures !M.R2(name := "")
  {}

  lemma R3Good1()
    ensures M.R3(fields := ["name", "email", "url"])
  {}

  lemma R3Broken1()
    ensures !M.R3(fields := ["name", "email"])
  {}

  lemma R4Good1()
    ensures M.R4(fields := ["name", "description", "owner", "plugins"])
  { M.R4Steps(); }

  lemma R4Good2()
    ensures M.R4(fields := ["name", "renames", "forceRemoveDeletedPlugins"])
  { M.R4Steps(); }

  lemma R4Broken1()
    ensures !M.R4(fields := ["name", "description", "owner", "plugins", "version"])
  { M.R4Steps(); }

  lemma R4Broken2()
    ensures !M.R4(fields := ["$schema", "name"])
  { M.R4Steps(); }

  lemma R4Broken3()
    ensures !M.R4(fields := ["name", "metadata"])
  { M.R4Steps(); }

  lemma R5Good1()
    ensures M.R5(fields := ["name", "source", "category", "tags"])
  { M.R5Steps(); }

  lemma R5Good2()
    ensures M.R5(fields := ["name", "source"])
  { M.R5Steps(); }

  lemma R5Broken1()
    ensures !M.R5(fields := ["name", "source", "description"])
  { M.R5Steps(); }

  lemma R5Broken2()
    ensures !M.R5(fields := ["name", "source", "version"])
  { M.R5Steps(); }

  lemma R5Broken3()
    ensures !M.R5(fields := ["name", "source", "engines"])
  { M.R5Steps(); }

  lemma R6Good1()
    ensures M.R6(name := "augur-api", source := "./plugins/augur-api")
  {}

  lemma R6Broken1()
    ensures !M.R6(name := "augur-api", source := "./plugins/augur-build")
  {}

  lemma R6Broken2()
    ensures !M.R6(name := "augur-api", source := "plugins/augur-api")
  {}

  lemma R6Broken3()
    ensures !M.R6(name := "augur-api", source := "")
  {}

  lemma R7Good1()
    ensures M.R7(listed := ["augur-api", "augur-build"], folders := ["augur-build", "augur-api"])
  { M.R7Steps(); }

  lemma R7Broken1()
    ensures !M.R7(listed := ["augur-api"], folders := ["augur-api", "augur-build"])
  { M.R7Steps(); }

  lemma R7Broken2()
    ensures !M.R7(listed := ["augur-api", "ghost"], folders := ["augur-api"])
  { M.R7Steps(); }

  lemma R8Good1()
    ensures M.R8(category := "productivity")
  {}

  lemma R8Broken1()
    ensures !M.R8(category := "erp")
  {}

  lemma R8Broken2()
    ensures !M.R8(category := "")
  {}

  lemma R9Good1()
    ensures M.R9(tags := ["claude-code-only", "mod"], files := ["hooks"], fields := ["name"], hooks := ["modules"])
  {}

  lemma R9Good2()
    ensures M.R9(tags := ["claude-code-only"], files := [".lsp.json"], fields := [], hooks := [])
  {}

  lemma R9Good3()
    ensures M.R9(tags := ["erp"], files := ["skills", ".mcp.json"], fields := ["name"], hooks := [])
  {}

  lemma R9Good4()
    ensures M.R9(tags := [], files := ["hooks"], fields := ["name"], hooks := ["hooks"])
  {}

  lemma R9Good5()
    ensures M.R9(tags := ["claude-code-only"], files := ["hooks"], fields := [], hooks := ["hooks"])
  {}

  lemma R9Broken1()
    ensures !M.R9(tags := ["mod"], files := ["hooks"], fields := ["name"], hooks := ["modules"])
  {}

  lemma R9Broken2()
    ensures !M.R9(tags := [], files := [".lsp.json"], fields := [], hooks := [])
  {}

  lemma R9Broken3()
    ensures !M.R9(tags := [], files := [], fields := ["lspServers"], hooks := [])
  {}

  lemma R9Broken4()
    ensures !M.R9(tags := [], files := ["hooks"], fields := [], hooks := ["hooks", "modules"])
  {}
}
