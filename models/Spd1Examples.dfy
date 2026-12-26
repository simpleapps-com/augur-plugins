// Generated from SPD-1.md's examples by Spec-proven; do not edit.
include "Spd1.dfy"

module SPD1Examples {
  import M = SPD1

  lemma R1Good1()
    ensures M.R1(fileName := "SPD-1.md", frontMatter := true)
  {}

  lemma R1Broken1()
    ensures !M.R1(fileName := "SPD-1.md", frontMatter := false)
  {}

  lemma R1Broken2()
    ensures !M.R1(fileName := "SPD-1.txt", frontMatter := true)
  {}

  lemma R2Good1()
    ensures M.R2(id := "SPD-1", fileName := "SPD-1.md")
  { M.R2Steps(); }

  lemma R2Good2()
    ensures M.R2(id := "ABC-WEB-1", fileName := "ABC-WEB-1.md")
  { M.R2Steps(); }

  lemma R2Good3()
    ensures M.R2(id := "ABC-WEB-UI-1", fileName := "ABC-WEB-UI-1.md")
  { M.R2Steps(); }

  lemma R2Broken1()
    ensures !M.R2(id := "SPD-1", fileName := "first.md")
  { M.R2Steps(); }

  lemma R2Broken2()
    ensures !M.R2(id := "ABC-1-2", fileName := "ABC-1-2.md")
  { M.R2Steps(); }

  lemma R3Good1()
    ensures M.R3(version := "2026.12.1")
  { M.R3Steps(); }

  lemma R3Broken1()
    ensures !M.R3(version := "")
  { M.R3Steps(); }

  lemma R4Good1()
    ensures M.R4(version := "2026.12.1")
  {}

  lemma R4Broken1()
    ensures !M.R4(version := "1.4.0")
  {}

  lemma R5Good1()
    ensures M.R5(updatedAt := "1985-04-12T23:20:50.52Z")
  { M.R5Steps(); }

  lemma R5Broken1()
    ensures !M.R5(updatedAt := "1985-04-12 23:20:50Z")
  { M.R5Steps(); }

  lemma R6Good1()
    ensures M.R6(status := "draft")
  {}

  lemma R6Good2()
    ensures M.R6(status := "approved")
  {}

  lemma R6Good3()
    ensures M.R6(status := "retired")
  {}

  lemma R6Broken1()
    ensures !M.R6(status := "final")
  {}

  lemma R6Broken2()
    ensures !M.R6(status := "")
  {}

  lemma R7Good1()
    ensures M.R7(numbers := [1, 2, 3])
  { M.R7Steps(); }

  lemma R7Good2()
    ensures M.R7(numbers := [])
  { M.R7Steps(); }

  lemma R7Broken1()
    ensures !M.R7(numbers := [1, 2, 1])
  { M.R7Steps(); }

  lemma R7Broken2()
    ensures !M.R7(numbers := [0])
  { M.R7Steps(); }

  lemma R8Good1()
    ensures M.R8(before := [1, 2], retiredBefore := [1], now := [1, 2, 3], retiredNow := [1])
  { M.R8Steps(); }

  lemma R8Good2()
    ensures M.R8(before := [], retiredBefore := [], now := [1], retiredNow := [])
  { M.R8Steps(); }

  lemma R8Broken1()
    ensures !M.R8(before := [1, 2], retiredBefore := [1], now := [1, 2], retiredNow := [])
  { M.R8Steps(); }

  lemma R8Broken2()
    ensures !M.R8(before := [1, 2], retiredBefore := [], now := [1], retiredNow := [])
  { M.R8Steps(); }

  lemma R9Good1()
    ensures M.R9(text := "It MUST run.")
  { M.R9Steps(); }

  lemma R9Broken1()
    ensures !M.R9(text := "It runs.")
  { M.R9Steps(); }

  lemma R10Good1()
    ensures M.R10(good := 1, broken := 1)
  {}

  lemma R10Broken1()
    ensures !M.R10(good := 1, broken := 0)
  {}

  lemma R11Good1()
    ensures M.R11(sections := ["examples", "bugs", "excuses"], listed := ["SPD-1-4"], known := ["SPD-1-3", "SPD-1-4"])
  { M.R11Steps(); }

  lemma R11Broken1()
    ensures !M.R11(sections := ["examples", "bugs", "excuses"], listed := ["SPD-1-99"], known := ["SPD-1-3", "SPD-1-4"])
  { M.R11Steps(); }

  lemma R11Broken2()
    ensures !M.R11(sections := ["examples", "bugs"], listed := [], known := [])
  { M.R11Steps(); }

  lemma R12Good1()
    ensures M.R12(status := "approved", dependencies := ["approved"])
  { M.R12Steps(); }

  lemma R12Good2()
    ensures M.R12(status := "draft", dependencies := ["draft"])
  { M.R12Steps(); }

  lemma R12Broken1()
    ensures !M.R12(status := "approved", dependencies := ["approved", "draft"])
  { M.R12Steps(); }

  lemma R12Broken2()
    ensures !M.R12(status := "approved", dependencies := ["retired"])
  { M.R12Steps(); }

  lemma R13Good1()
    ensures M.R13(status := "draft", named := ["2026.12.1"], current := ["2026.12.1"])
  {}

  lemma R13Good2()
    ensures M.R13(status := "retired", named := ["2026.12.1"], current := ["2026.12.2"])
  {}

  lemma R13Broken1()
    ensures !M.R13(status := "draft", named := ["2026.12.1"], current := ["2026.12.2"])
  {}

  lemma R14Good1()
    ensures M.R14(changed := true, before := "2026.12.1", now := "2026.12.2")
  {}

  lemma R14Broken1()
    ensures !M.R14(changed := true, before := "2026.12.1", now := "2026.12.1")
  {}

  lemma R15Good1()
    ensures M.R15(status := "approved", approvedBy := "tool", onlyVersionsChanged := true)
  {}

  lemma R15Good2()
    ensures M.R15(status := "draft", approvedBy := "", onlyVersionsChanged := false)
  {}

  lemma R15Broken1()
    ensures !M.R15(status := "approved", approvedBy := "tool", onlyVersionsChanged := false)
  {}

  lemma R15Broken2()
    ensures !M.R15(status := "approved", approvedBy := "", onlyVersionsChanged := true)
  {}

  lemma R16Good1()
    ensures M.R16(reasons := ["The vendor's file has no version."])
  { M.R16Steps(); }

  lemma R16Broken1()
    ensures !M.R16(reasons := [" "])
  { M.R16Steps(); }

  lemma R17Good1()
    ensures M.R17(retired := true, good := 0, broken := 0)
  {}

  lemma R17Broken1()
    ensures !M.R17(retired := false, good := 0, broken := 0)
  {}

  lemma R18Good1()
    ensures M.R18(level := "MUST", met := false, excused := true, verdict := "excused")
  {}

  lemma R18Good2()
    ensures M.R18(level := "MUST NOT", met := false, excused := false, verdict := "blocks")
  {}

  lemma R18Good3()
    ensures M.R18(level := "SHOULD", met := false, excused := false, verdict := "quiet")
  {}

  lemma R18Good4()
    ensures M.R18(level := "MUST", met := true, excused := true, verdict := "stale excuse")
  {}

  lemma R18Broken1()
    ensures !M.R18(level := "MUST", met := false, excused := true, verdict := "met")
  {}

  lemma R18Broken2()
    ensures !M.R18(level := "SHOULD", met := false, excused := false, verdict := "blocks")
  {}

  lemma R19Good1()
    ensures M.R19(status := "retired", approvedBy := "person")
  {}

  lemma R19Good2()
    ensures M.R19(status := "draft", approvedBy := "")
  {}

  lemma R19Broken1()
    ensures !M.R19(status := "retired", approvedBy := "tool")
  {}

  lemma R19Broken2()
    ensures !M.R19(status := "retired", approvedBy := "")
  {}

  lemma R20Good1()
    ensures M.R20(statusBefore := "retired", before := "2026.12.1", status := "draft", now := "2026.12.2")
  {}

  lemma R20Good2()
    ensures M.R20(statusBefore := "retired", before := "2026.12.1", status := "retired", now := "2026.12.1")
  {}

  lemma R20Good3()
    ensures M.R20(statusBefore := "draft", before := "2026.12.1", status := "approved", now := "2026.12.1")
  {}

  lemma R20Broken1()
    ensures !M.R20(statusBefore := "retired", before := "2026.12.1", status := "approved", now := "2026.12.2")
  {}

  lemma R20Broken2()
    ensures !M.R20(statusBefore := "retired", before := "2026.12.1", status := "draft", now := "2026.12.1")
  {}

  lemma R21Good1()
    ensures M.R21(spdSpecs := ["SPD-1"], heldTo := ["SPD-1"])
  { M.R21Steps(); }

  lemma R21Broken1()
    ensures !M.R21(spdSpecs := ["SPD-1", "SPD-2"], heldTo := ["SPD-1"])
  { M.R21Steps(); }

  lemma R22Good1()
    ensures M.R22(excused := ["SPD-1-5", "ABC-1-1"])
  { M.R22Steps(); }

  lemma R22Good2()
    ensures M.R22(excused := [])
  { M.R22Steps(); }

  lemma R22Broken1()
    ensures !M.R22(excused := ["SPD-1-15"])
  { M.R22Steps(); }

  lemma R22Broken2()
    ensures !M.R22(excused := ["SPD-1-19"])
  { M.R22Steps(); }

  lemma R22Broken3()
    ensures !M.R22(excused := ["SPD-1-21"])
  { M.R22Steps(); }

  lemma R22Broken4()
    ensures !M.R22(excused := ["SPD-1-22"])
  { M.R22Steps(); }

  lemma R23Good1()
    ensures M.R23(name := "A spec has a version")
  { M.R23Steps(); }

  lemma R23Broken1()
    ensures !M.R23(name := "")
  { M.R23Steps(); }

  lemma R24Good1()
    ensures M.R24(reason := "A refund is a record of its own.")
  { M.R24Steps(); }

  lemma R24Broken1()
    ensures !M.R24(reason := "")
  { M.R24Steps(); }

  lemma R25Good1()
    ensures M.R25(appliesTo := "Every order, paid or not.")
  { M.R25Steps(); }

  lemma R25Broken1()
    ensures !M.R25(appliesTo := "")
  { M.R25Steps(); }

  lemma R27Good1()
    ensures M.R27(status := "approved", proof := "Every total.", planned := "")
  { M.R27Steps(); }

  lemma R27Good2()
    ensures M.R27(status := "draft", proof := "", planned := "Every total.")
  { M.R27Steps(); }

  lemma R27Good3()
    ensures M.R27(status := "retired", proof := "", planned := "")
  { M.R27Steps(); }

  lemma R27Broken1()
    ensures !M.R27(status := "approved", proof := "", planned := "Every total.")
  { M.R27Steps(); }

  lemma R27Broken2()
    ensures !M.R27(status := "draft", proof := "", planned := "")
  { M.R27Steps(); }

  lemma R28Good1()
    ensures M.R28(proof := "Every total.", planned := "", review := "Nothing.")
  { M.R28Steps(); }

  lemma R28Good2()
    ensures M.R28(proof := "", planned := "", review := "Read the wording.")
  { M.R28Steps(); }

  lemma R28Broken1()
    ensures !M.R28(proof := "Every total.", planned := "", review := "")
  { M.R28Steps(); }

  lemma R28Broken2()
    ensures !M.R28(proof := "", planned := "Every total.", review := "")
  { M.R28Steps(); }

  lemma R29Good1()
    ensures M.R29(cited := ["ABC-2"], dependsOn := ["ABC-2", "ABC-3"])
  { M.R29Steps(); }

  lemma R29Good2()
    ensures M.R29(cited := [], dependsOn := [])
  { M.R29Steps(); }

  lemma R29Broken1()
    ensures !M.R29(cited := ["ABC-2", "ABC-4"], dependsOn := ["ABC-2", "ABC-3"])
  { M.R29Steps(); }

  lemma R29Broken2()
    ensures !M.R29(cited := ["ABC-2"], dependsOn := [])
  { M.R29Steps(); }

  lemma R30Good1()
    ensures M.R30(ids := ["ABC-1", "ABC-2", "ABC-3"], dependsOn := [["ABC-2", "ABC-3"], ["ABC-3"], []])
  { M.R30Steps(); }

  lemma R30Good2()
    ensures M.R30(ids := ["ABC-1"], dependsOn := [["SPD-1"]])
  { M.R30Steps(); }

  lemma R30Broken1()
    ensures !M.R30(ids := ["ABC-1", "ABC-2"], dependsOn := [["ABC-2"], ["ABC-1"]])
  { M.R30Steps(); }

  lemma R30Broken2()
    ensures !M.R30(ids := ["ABC-1"], dependsOn := [["ABC-1"]])
  { M.R30Steps(); }

  lemma R30Broken3()
    ensures !M.R30(ids := ["ABC-1", "ABC-2", "ABC-3"], dependsOn := [["ABC-2"], ["ABC-3"], ["ABC-1"]])
  { M.R30Steps(); }

  lemma R31Good1()
    ensures M.R31(settled := "fixed", excused := false)
  { M.R31Steps(); }

  lemma R31Good2()
    ensures M.R31(settled := "excused", excused := true)
  { M.R31Steps(); }

  lemma R31Good3()
    ensures M.R31(settled := "issue #12", excused := false)
  { M.R31Steps(); }

  lemma R31Good4()
    ensures M.R31(settled := "spec corrected", excused := false)
  { M.R31Steps(); }

  lemma R31Broken1()
    ensures !M.R31(settled := "excused", excused := false)
  { M.R31Steps(); }

  lemma R31Broken2()
    ensures !M.R31(settled := "later", excused := false)
  { M.R31Steps(); }

  lemma R31Broken3()
    ensures !M.R31(settled := "issue ", excused := false)
  { M.R31Steps(); }

  lemma R32Good1()
    ensures M.R32(statusBefore := "approved", status := "approved")
  {}

  lemma R32Good2()
    ensures M.R32(statusBefore := "approved", status := "retired")
  {}

  lemma R32Good3()
    ensures M.R32(statusBefore := "draft", status := "draft")
  {}

  lemma R32Broken1()
    ensures !M.R32(statusBefore := "approved", status := "draft")
  {}

  lemma R33Good1()
    ensures M.R33(index := ["ABC-1 draft"], current := ["ABC-1 draft"])
  { M.R33Steps(); }

  lemma R33Broken1()
    ensures !M.R33(index := ["ABC-1 draft"], current := ["ABC-1 approved"])
  { M.R33Steps(); }

  lemma R33Broken2()
    ensures !M.R33(index := [], current := ["ABC-1 draft"])
  { M.R33Steps(); }

  lemma R34Good1()
    ensures M.R34(status := "draft", links := ["https://calver.org"], listed := ["https://calver.org"], readOn := ["2026-12-24"], updatedAt := "2026-12-24T20:15:00Z", changedSince := "2026-12-24T18:34:30Z")
  { M.R34Steps(); }

  lemma R34Good2()
    ensures M.R34(status := "approved", links := ["https://calver.org"], listed := ["https://calver.org"], readOn := ["2026-11-03"], updatedAt := "2026-12-24T20:15:00Z", changedSince := "")
  { M.R34Steps(); }

  lemma R34Good3()
    ensures M.R34(status := "draft", links := [], listed := [], readOn := [], updatedAt := "2026-12-24T20:15:00Z", changedSince := "")
  { M.R34Steps(); }

  lemma R34Good4()
    ensures M.R34(status := "retired", links := ["https://calver.org"], listed := [], readOn := [], updatedAt := "2026-12-24T20:15:00Z", changedSince := "")
  { M.R34Steps(); }

  lemma R34Broken1()
    ensures !M.R34(status := "draft", links := ["https://calver.org"], listed := ["https://calver.org"], readOn := ["2026-11-03"], updatedAt := "2026-12-24T20:15:00Z", changedSince := "2026-12-01T09:00:00Z")
  { M.R34Steps(); }

  lemma R34Broken2()
    ensures !M.R34(status := "draft", links := ["https://calver.org"], listed := [], readOn := [], updatedAt := "2026-12-24T20:15:00Z", changedSince := "")
  { M.R34Steps(); }

  lemma R34Broken3()
    ensures !M.R34(status := "draft", links := ["https://calver.org"], listed := ["https://calver.org"], readOn := ["2026-12-25"], updatedAt := "2026-12-24T20:15:00Z", changedSince := "")
  { M.R34Steps(); }

  lemma R34Broken4()
    ensures !M.R34(status := "draft", links := ["https://calver.org"], listed := ["https://calver.org"], readOn := ["2026-02-30"], updatedAt := "2026-12-24T20:15:00Z", changedSince := "")
  { M.R34Steps(); }

  lemma R34Broken5()
    ensures !M.R34(status := "draft", links := ["https://calver.org"], listed := ["https://calver.org"], readOn := [""], updatedAt := "2026-12-24T20:15:00Z", changedSince := "")
  { M.R34Steps(); }

  lemma R35Good1()
    ensures M.R35(file := "ABC-1.md", sameId := ["ABC-1.md"])
  { M.R35Steps(); }

  lemma R35Good2()
    ensures M.R35(file := "ABC-1.md", sameId := [])
  { M.R35Steps(); }

  lemma R35Broken1()
    ensures !M.R35(file := "ABC-1.md", sameId := ["ABC-1.md", "../drafts/ABC-1-new.md"])
  { M.R35Steps(); }

  lemma R35Broken2()
    ensures !M.R35(file := "ABC-1.md", sameId := ["../drafts/ABC-1.md"])
  { M.R35Steps(); }

  lemma R36Good1()
    ensures M.R36(named := ["Orders.AHeldOrderIsNeverLate"], lemmas := ["Orders.AHeldOrderIsNeverLate", "Orders.APaidOrderShips"])
  { M.R36Steps(); }

  lemma R36Broken1()
    ensures !M.R36(named := ["Orders.AHeldOrderIsNeverLate"], lemmas := ["Orders.APaidOrderShips"])
  { M.R36Steps(); }

  lemma R36Broken2()
    ensures !M.R36(named := [], lemmas := ["Orders.APaidOrderShips"])
  { M.R36Steps(); }

  lemma R37Good1()
    ensures M.R37(subjects := ["shop", "help", "lint"], judged := ["shop", "help"], leftOut := ["lint"])
  { M.R37Steps(); }

  lemma R37Broken1()
    ensures !M.R37(subjects := ["shop", "help"], judged := ["shop"], leftOut := [])
  { M.R37Steps(); }

  lemma R37Broken2()
    ensures !M.R37(subjects := ["shop"], judged := ["shop"], leftOut := ["shop"])
  { M.R37Steps(); }

  lemma R37Broken3()
    ensures !M.R37(subjects := [], judged := ["shop"], leftOut := [])
  { M.R37Steps(); }
}
