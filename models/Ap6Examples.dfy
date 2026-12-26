// Generated from AP-6.md's examples by Spec-proven; do not edit.
include "Ap6.dfy"

module AP6Examples {
  import M = AP6

  lemma R1Good1()
    ensures M.R1(lines := 199)
  {}

  lemma R1Good2()
    ensures M.R1(lines := 1)
  {}

  lemma R1Broken1()
    ensures !M.R1(lines := 200)
  {}

  lemma R1Broken2()
    ensures !M.R1(lines := 500)
  {}

  lemma R2Good1()
    ensures M.R2(linked := ["Home", "_Sidebar"])
  { M.R2Steps(); }

  lemma R2Good2()
    ensures M.R2(linked := ["_Sidebar", "Mods", "Home"])
  { M.R2Steps(); }

  lemma R2Broken1()
    ensures !M.R2(linked := ["Home"])
  { M.R2Steps(); }

  lemma R2Broken2()
    ensures !M.R2(linked := [])
  { M.R2Steps(); }

  lemma R2Broken3()
    ensures !M.R2(linked := ["_Sidebar"])
  { M.R2Steps(); }

  lemma R3Good1()
    ensures M.R3(linked := ["wiki/Proofs.md#rules"], there := ["wiki/Proofs.md#rules"])
  { M.R3Steps(); }

  lemma R3Good2()
    ensures M.R3(linked := [], there := [])
  { M.R3Steps(); }

  lemma R3Broken1()
    ensures !M.R3(linked := ["wiki/Proofs.md#rule"], there := [])
  { M.R3Steps(); }

  lemma R3Broken2()
    ensures !M.R3(linked := ["wiki/A.md", "wiki/B.md"], there := ["wiki/A.md"])
  { M.R3Steps(); }

  lemma R4Good1()
    ensures M.R4(copy := "a1", core := "a1")
  {}

  lemma R4Broken1()
    ensures !M.R4(copy := "b2", core := "a1")
  {}

  lemma R4Broken2()
    ensures !M.R4(copy := "", core := "a1")
  {}

  lemma R5Good1()
    ensures M.R5(rules := ["bash-simplicity", "git-safety", "lessons", "no-memory", "project", "subagent-briefing", "verify-before-asserting", "work-habits"])
  { M.R5Steps(); }

  lemma R5Broken1()
    ensures !M.R5(rules := ["bash-simplicity", "lessons", "no-memory", "subagent-briefing", "verify-before-asserting", "work-habits"])
  { M.R5Steps(); }

  lemma R5Broken2()
    ensures !M.R5(rules := [])
  { M.R5Steps(); }

  lemma R5Broken3()
    ensures !M.R5(rules := ["bash-simplicity", "git-safety", "lessons", "no-memory", "subagent-briefing", "verify-before-asserting"])
  { M.R5Steps(); }

  lemma R5Broken4()
    ensures !M.R5(rules := ["git-safety", "lessons", "no-memory", "subagent-briefing", "verify-before-asserting", "work-habits"])
  { M.R5Steps(); }

  lemma R6Good1()
    ensures M.R6(fields := ["paths"])
  { M.R6Steps(); }

  lemma R6Good2()
    ensures M.R6(fields := [])
  { M.R6Steps(); }

  lemma R6Broken1()
    ensures !M.R6(fields := ["path"])
  { M.R6Steps(); }

  lemma R6Broken2()
    ensures !M.R6(fields := ["paths", "globs"])
  { M.R6Steps(); }

  lemma R7Good1()
    ensures M.R7(patterns := ["**/models/**"])
  { M.R7Steps(); }

  lemma R7Good2()
    ensures M.R7(patterns := [])
  { M.R7Steps(); }

  lemma R7Broken1()
    ensures !M.R7(patterns := ["models/**"])
  { M.R7Steps(); }

  lemma R7Broken2()
    ensures !M.R7(patterns := ["**/models/**", "scripts/*.ts"])
  { M.R7Steps(); }

  lemma R7Broken3()
    ensures !M.R7(patterns := ["*"])
  { M.R7Steps(); }

  lemma R8Good1()
    ensures M.R8(words := 300)
  {}

  lemma R8Good2()
    ensures M.R8(words := 0)
  {}

  lemma R8Broken1()
    ensures !M.R8(words := 301)
  {}

  lemma R8Broken2()
    ensures !M.R8(words := 900)
  {}

  lemma R9Good1()
    ensures M.R9(agents := false, imported := false)
  {}

  lemma R9Good2()
    ensures M.R9(agents := true, imported := true)
  {}

  lemma R9Good3()
    ensures M.R9(agents := false, imported := true)
  {}

  lemma R9Broken1()
    ensures !M.R9(agents := true, imported := false)
  {}

  lemma R12Good1()
    ensures M.R12(words := ["2026-12-24", "plugins/repo", "2119"])
  { M.R12Steps(); }

  lemma R12Good2()
    ensures M.R12(words := [])
  { M.R12Steps(); }

  lemma R12Broken1()
    ensures !M.R12(words := ["plugins/repo", "1.4.0"])
  { M.R12Steps(); }

  lemma R12Broken2()
    ensures !M.R12(words := ["2026.12.1"])
  { M.R12Steps(); }

  lemma R12Broken3()
    ensures !M.R12(words := ["/Users/me/repo"])
  { M.R12Steps(); }

  lemma R12Broken4()
    ensures !M.R12(words := ["/home/me/repo"])
  { M.R12Steps(); }

  lemma R13Good1()
    ensures M.R13(lines := [])
  {}

  lemma R13Broken1()
    ensures !M.R13(lines := [7])
  {}

  lemma R13Broken2()
    ensures !M.R13(lines := [1, 2])
  {}

  lemma R14Good1()
    ensures M.R14(rules := 1, whys := 1, dates := 1)
  {}

  lemma R14Good2()
    ensures M.R14(rules := 2, whys := 1, dates := 2)
  {}

  lemma R14Broken1()
    ensures !M.R14(rules := 1, whys := 0, dates := 1)
  {}

  lemma R14Broken2()
    ensures !M.R14(rules := 0, whys := 1, dates := 1)
  {}

  lemma R14Broken3()
    ensures !M.R14(rules := 1, whys := 2, dates := 1)
  {}

  lemma R14Broken4()
    ensures !M.R14(rules := 1, whys := 1, dates := 0)
  {}

  lemma R17Good1()
    ensures M.R17(words := ["must", "verify"])
  { M.R17Steps(); }

  lemma R17Good2()
    ensures M.R17(words := [])
  { M.R17Steps(); }

  lemma R17Broken1()
    ensures !M.R17(words := ["try", "to", "verify", "try to", "to verify"])
  { M.R17Steps(); }

  lemma R17Broken2()
    ensures !M.R17(words := ["prefer"])
  { M.R17Steps(); }

  lemma R17Broken3()
    ensures !M.R17(words := ["avoid"])
  { M.R17Steps(); }
}
