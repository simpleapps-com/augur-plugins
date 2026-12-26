// Generated from AP-4.md's examples by Spec-proven; do not edit.
include "Ap4.dfy"

module AP4Examples {
  import M = AP4

  lemma R1Good1()
    ensures M.R1(fields := ["name", "description", "license"])
  { M.R1Steps(); }

  lemma R1Good2()
    ensures M.R1(fields := ["name", "description"])
  { M.R1Steps(); }

  lemma R1Good3()
    ensures M.R1(fields := ["name", "description", "license", "compatibility", "metadata", "allowed-tools"])
  { M.R1Steps(); }

  lemma R1Broken1()
    ensures !M.R1(fields := ["name", "description", "argument-hint"])
  { M.R1Steps(); }

  lemma R1Broken2()
    ensures !M.R1(fields := ["name"])
  { M.R1Steps(); }

  lemma R1Broken3()
    ensures !M.R1(fields := [])
  { M.R1Steps(); }

  lemma R2Good1()
    ensures M.R2(name := "launcher", folder := "launcher")
  {}

  lemma R2Broken1()
    ensures !M.R2(name := "launch", folder := "launcher")
  {}

  lemma R3Good1()
    ensures M.R3(name := "code-docs")
  { M.R3Steps(); }

  lemma R3Good2()
    ensures M.R3(name := "a")
  { M.R3Steps(); }

  lemma R3Good3()
    ensures M.R3(name := "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa")
  { M.R3Steps(); }

  lemma R3Broken1()
    ensures !M.R3(name := "code--docs")
  { M.R3Steps(); }

  lemma R3Broken2()
    ensures !M.R3(name := "")
  { M.R3Steps(); }

  lemma R3Broken3()
    ensures !M.R3(name := "-docs")
  { M.R3Steps(); }

  lemma R3Broken4()
    ensures !M.R3(name := "docs-")
  { M.R3Steps(); }

  lemma R3Broken5()
    ensures !M.R3(name := "Docs")
  { M.R3Steps(); }

  lemma R3Broken6()
    ensures !M.R3(name := "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa")
  { M.R3Steps(); }

  lemma R4Good1()
    ensures M.R4(name := "code-docs")
  { M.R4Steps(); }

  lemma R4Good2()
    ensures M.R4(name := "claud")
  { M.R4Steps(); }

  lemma R4Broken1()
    ensures !M.R4(name := "claude-tools")
  { M.R4Steps(); }

  lemma R4Broken2()
    ensures !M.R4(name := "my-anthropic-helper")
  { M.R4Steps(); }

  lemma R5Good1()
    ensures M.R5(characters := 1024)
  {}

  lemma R5Good2()
    ensures M.R5(characters := 1)
  {}

  lemma R5Broken1()
    ensures !M.R5(characters := 1025)
  {}

  lemma R5Broken2()
    ensures !M.R5(characters := 0)
  {}

  lemma R6Good1()
    ensures M.R6(description := "Reads clones/[name].")
  { M.R6Steps(); }

  lemma R6Broken1()
    ensures !M.R6(description := "Reads clones/<name>.")
  { M.R6Steps(); }

  lemma R6Broken2()
    ensures !M.R6(description := "<")
  { M.R6Steps(); }

  lemma R6Broken3()
    ensures !M.R6(description := ">")
  { M.R6Steps(); }

  lemma R7Good1()
    ensures M.R7(lines := 126, characters := 11000)
  {}

  lemma R7Good2()
    ensures M.R7(lines := 499, characters := 13461)
  {}

  lemma R7Broken1()
    ensures !M.R7(lines := 140, characters := 16000)
  {}

  lemma R7Broken2()
    ensures !M.R7(lines := 500, characters := 9000)
  {}

  lemma R7Broken3()
    ensures !M.R7(lines := 499, characters := 13462)
  {}

  lemma R8Good1()
    ensures M.R8(references := ["references/audit.md"], named := ["references/audit.md"])
  { M.R8Steps(); }

  lemma R8Good2()
    ensures M.R8(references := [], named := [])
  { M.R8Steps(); }

  lemma R8Broken1()
    ensures !M.R8(references := ["references/audit.md", "references/write.md"], named := ["references/audit.md"])
  { M.R8Steps(); }

  lemma R9Good1()
    ensures M.R9(linked := ["references/audit.md"], files := ["SKILL.md", "references/audit.md"])
  { M.R9Steps(); }

  lemma R9Good2()
    ensures M.R9(linked := [], files := ["SKILL.md"])
  { M.R9Steps(); }

  lemma R9Broken1()
    ensures !M.R9(linked := ["references/audits.md"], files := ["SKILL.md", "references/audit.md"])
  { M.R9Steps(); }

  lemma R10Good1()
    ensures M.R10(lines := 174, headings := ["Contents", "The folders"])
  {}

  lemma R10Good2()
    ensures M.R10(lines := 100, headings := [])
  {}

  lemma R10Broken1()
    ensures !M.R10(lines := 101, headings := ["The files", "A rule"])
  {}

  lemma R10Broken2()
    ensures !M.R10(lines := 101, headings := [])
  {}

  lemma R11Good1()
    ensures M.R11(words := [])
  { M.R11Steps(); }

  lemma R11Good2()
    ensures M.R11(words := ["__init__"])
  { M.R11Steps(); }

  lemma R11Broken1()
    ensures !M.R11(words := ["mcp__claude_ai_Example__list"])
  { M.R11Steps(); }

  lemma R11Broken2()
    ensures !M.R11(words := ["__init__", "mcp__plugin_example__list"])
  { M.R11Steps(); }

  lemma R12Good1()
    ensures M.R12(blocks := ["help"])
  {}

  lemma R12Broken1()
    ensures !M.R12(blocks := ["git-safeguard"])
  {}

  lemma R12Broken2()
    ensures !M.R12(blocks := [])
  {}

  lemma R13Good1()
    ensures M.R13(copies := ["a1", "a1"])
  { M.R13Steps(); }

  lemma R13Good2()
    ensures M.R13(copies := ["a1"])
  { M.R13Steps(); }

  lemma R13Broken1()
    ensures !M.R13(copies := ["a1", "a1", "b2"])
  { M.R13Steps(); }

  lemma R14Good1()
    ensures M.R14(marks := 4, blocks := 2)
  {}

  lemma R14Good2()
    ensures M.R14(marks := 0, blocks := 0)
  {}

  lemma R14Broken1()
    ensures !M.R14(marks := 3, blocks := 1)
  {}

  lemma R15Good1()
    ensures M.R15(command := "launcher", skills := ["launcher", "repo"])
  {}

  lemma R15Broken1()
    ensures !M.R15(command := "launch", skills := ["launcher", "repo"])
  {}

  lemma R15Broken2()
    ensures !M.R15(command := "launcher", skills := [])
  {}

  lemma R16Good1()
    ensures M.R16(command := "Installs cld.", skill := "Installs cld.")
  {}

  lemma R16Broken1()
    ensures !M.R16(command := "Run the launcher.", skill := "Installs cld.")
  {}

  lemma R17Good1()
    ensures M.R17(hint := "[write | audit | help]")
  { M.R17Steps(); }

  lemma R17Good2()
    ensures M.R17(hint := "[help]")
  { M.R17Steps(); }

  lemma R17Good3()
    ensures M.R17(hint := "[load | help] [...]")
  { M.R17Steps(); }

  lemma R17Broken1()
    ensures !M.R17(hint := "[write | audit]")
  { M.R17Steps(); }

  lemma R17Broken2()
    ensures !M.R17(hint := "")
  { M.R17Steps(); }

  lemma R17Broken3()
    ensures !M.R17(hint := "[helper]")
  { M.R17Steps(); }

  lemma R18Good1()
    ensures M.R18(command := "launcher", named := ["launcher"], placeholders := ["$ARGUMENTS"])
  { M.R18Steps(); }

  lemma R18Broken1()
    ensures !M.R18(command := "launcher", named := ["launcher"], placeholders := [])
  { M.R18Steps(); }

  lemma R18Broken2()
    ensures !M.R18(command := "launcher", named := ["launcher", "repo"], placeholders := ["$ARGUMENTS"])
  { M.R18Steps(); }

  lemma R18Broken3()
    ensures !M.R18(command := "launcher", named := [], placeholders := ["$ARGUMENTS"])
  { M.R18Steps(); }

  lemma R19Good1()
    ensures M.R19(changes := "yes", blocks := ["help", "live-data"])
  { M.R19Steps(); }

  lemma R19Good2()
    ensures M.R19(changes := "no", blocks := ["help"])
  { M.R19Steps(); }

  lemma R19Broken1()
    ensures !M.R19(changes := "yes", blocks := ["help"])
  { M.R19Steps(); }

  lemma R19Broken2()
    ensures !M.R19(changes := "unlisted", blocks := ["help"])
  { M.R19Steps(); }

  lemma R19Broken3()
    ensures !M.R19(changes := "", blocks := [])
  { M.R19Steps(); }

  lemma R20Good1()
    ensures M.R20(headings := ["Where it runs", "Steps"])
  { M.R20Steps(); }

  lemma R20Broken1()
    ensures !M.R20(headings := ["Steps", "Help"])
  { M.R20Steps(); }

  lemma R20Broken2()
    ensures !M.R20(headings := [])
  { M.R20Steps(); }

  lemma R20Broken3()
    ensures !M.R20(headings := ["Where it Runs"])
  { M.R20Steps(); }
}
