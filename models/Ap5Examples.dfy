// Generated from AP-5.md's examples by Spec-proven; do not edit.
include "Ap5.dfy"

module AP5Examples {
  import M = AP5

  lemma R1Good1()
    ensures M.R1(linked := ["Plugin-Format#versioning", "specs/AP-2.md"], there := ["Plugin-Format", "Plugin-Format#versioning", "specs/AP-2.md"])
  { M.R1Steps(); }

  lemma R1Good2()
    ensures M.R1(linked := [], there := [])
  { M.R1Steps(); }

  lemma R1Broken1()
    ensures !M.R1(linked := ["Plugin-Format#versions"], there := ["Plugin-Format", "Plugin-Format#versioning"])
  { M.R1Steps(); }

  lemma R1Broken2()
    ensures !M.R1(linked := ["Mods"], there := [])
  { M.R1Steps(); }

  lemma R1Broken3()
    ensures !M.R1(linked := ["mods"], there := ["Mods"])
  { M.R1Steps(); }

  lemma R1Broken4()
    ensures !M.R1(linked := ["Mods", "specs/AP-99.md"], there := ["Mods", "specs/AP-2.md"])
  { M.R1Steps(); }

  lemma R2Good1()
    ensures M.R2(pages := ["Home", "Mods"], listed := ["Home", "Mods"])
  { M.R2Steps(); }

  lemma R2Good2()
    ensures M.R2(pages := ["Home"], listed := ["Home", "Mods"])
  { M.R2Steps(); }

  lemma R2Broken1()
    ensures !M.R2(pages := ["Home", "Mods", "Proofs"], listed := ["Home", "Mods"])
  { M.R2Steps(); }

  lemma R2Broken2()
    ensures !M.R2(pages := ["Home"], listed := [])
  { M.R2Steps(); }

  lemma R3Good1()
    ensures M.R3(words := 4, recorded := 4)
  {}

  lemma R3Good2()
    ensures M.R3(words := 0, recorded := 0)
  {}

  lemma R3Good3()
    ensures M.R3(words := 3, recorded := 4)
  {}

  lemma R3Broken1()
    ensures !M.R3(words := 5, recorded := 4)
  {}

  lemma R3Broken2()
    ensures !M.R3(words := 1, recorded := 0)
  {}

  lemma R4Good1()
    ensures M.R4(lines := [])
  {}

  lemma R4Broken1()
    ensures !M.R4(lines := [12])
  {}

  lemma R4Broken2()
    ensures !M.R4(lines := [1, 2])
  {}

  lemma R5Good1()
    ensures M.R5(words := 15000, budget := 20000)
  {}

  lemma R5Good2()
    ensures M.R5(words := 10, budget := 13)
  {}

  lemma R5Good3()
    ensures M.R5(words := 15384, budget := 20000)
  {}

  lemma R5Broken1()
    ensures !M.R5(words := 15724, budget := 20000)
  {}

  lemma R5Broken2()
    ensures !M.R5(words := 10, budget := 12)
  {}

  lemma R5Broken3()
    ensures !M.R5(words := 15385, budget := 20000)
  {}

  lemma R6Good1()
    ensures M.R6(budget := 25000, usual := 20000, reason := "A large integration catalogue needs the room")
  { M.R6Steps(); }

  lemma R6Good2()
    ensures M.R6(budget := 20000, usual := 20000, reason := "")
  { M.R6Steps(); }

  lemma R6Good3()
    ensures M.R6(budget := 15000, usual := 20000, reason := "")
  { M.R6Steps(); }

  lemma R6Broken1()
    ensures !M.R6(budget := 25000, usual := 20000, reason := "")
  { M.R6Steps(); }

  lemma R6Broken2()
    ensures !M.R6(budget := 20001, usual := 20000, reason := " ")
  { M.R6Steps(); }

  lemma R7Good1()
    ensures M.R7(required := ["Home", "_Sidebar", "Deployment", "Testing"], names := ["Deployment", "Home", "Mods", "Testing", "_Sidebar"])
  { M.R7Steps(); }

  lemma R7Good2()
    ensures M.R7(required := ["Home"], names := ["Home", "Mods"])
  { M.R7Steps(); }

  lemma R7Broken1()
    ensures !M.R7(required := ["Home", "_Sidebar", "Deployment", "Testing"], names := ["Deployment", "Home", "_Sidebar"])
  { M.R7Steps(); }

  lemma R7Broken2()
    ensures !M.R7(required := ["Home"], names := ["home"])
  { M.R7Steps(); }

  lemma R8Good1()
    ensures M.R8(settings := ["Deployment repo-merge", "Development code-checks"], known := ["Deployment repo-merge", "Deployment repo-release", "Development code-checks"])
  { M.R8Steps(); }

  lemma R8Good2()
    ensures M.R8(settings := [], known := [])
  { M.R8Steps(); }

  lemma R8Broken1()
    ensures !M.R8(settings := ["Development repo-merge"], known := ["Deployment repo-merge", "Development code-checks"])
  { M.R8Steps(); }

  lemma R8Broken2()
    ensures !M.R8(settings := ["Deployment repo-merg"], known := ["Deployment repo-merge"])
  { M.R8Steps(); }

  lemma R8Broken3()
    ensures !M.R8(settings := ["Deployment repo-merge", "Deployment repo-merge"], known := ["Deployment repo-merge"])
  { M.R8Steps(); }

  lemma R9Good1()
    ensures M.R9(settings := ["Deployment repo-release", "Deployment repo-deploy", "Development code-checks"])
  {}

  lemma R9Good2()
    ensures M.R9(settings := ["Development code-checks", "Deployment repo-merge", "Deployment repo-deploy", "Deployment repo-release"])
  {}

  lemma R9Broken1()
    ensures !M.R9(settings := ["Deployment repo-release", "Development code-checks"])
  {}

  lemma R9Broken2()
    ensures !M.R9(settings := [])
  {}

  lemma R9Broken3()
    ensures !M.R9(settings := ["Deployment repo-deploy", "Development code-checks"])
  {}

  lemma R9Broken4()
    ensures !M.R9(settings := ["Deployment repo-release", "Deployment repo-deploy"])
  {}

  lemma R12Good1()
    ensures M.R12(lines := 3)
  {}

  lemma R12Good2()
    ensures M.R12(lines := 0)
  {}

  lemma R12Broken1()
    ensures !M.R12(lines := 4)
  {}

  lemma R12Broken2()
    ensures !M.R12(lines := 40)
  {}
}
