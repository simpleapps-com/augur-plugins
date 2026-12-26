// Generated from AP-1.md's examples by Spec-proven; do not edit.
include "Ap1.dfy"

module AP1Examples {
  import M = AP1

  lemma R1Good1()
    ensures M.R1(version := "2026.12.1")
  {}

  lemma R1Good2()
    ensures M.R1(version := "2026.1.10")
  {}

  lemma R1Broken1()
    ensures !M.R1(version := "2026.01.1")
  {}

  lemma R1Broken2()
    ensures !M.R1(version := "1.4.0")
  {}

  lemma R1Broken3()
    ensures !M.R1(version := "")
  {}

  lemma R2Good1()
    ensures M.R2(id := "AP-1")
  { M.R2Steps(); }

  lemma R2Broken1()
    ensures !M.R2(id := "APX-1")
  { M.R2Steps(); }

  lemma R2Broken2()
    ensures !M.R2(id := "SPD-1")
  { M.R2Steps(); }

  lemma R2Broken3()
    ensures !M.R2(id := "")
  { M.R2Steps(); }

  lemma R3Good1()
    ensures M.R3(proved := ["AP-1-1", "AP-1-2"], given := ["AP-1-1", "AP-1-2"])
  { M.R3Steps(); }

  lemma R3Good2()
    ensures M.R3(proved := [], given := [])
  { M.R3Steps(); }

  lemma R3Broken1()
    ensures !M.R3(proved := ["AP-1-1", "AP-1-2"], given := ["AP-1-1"])
  { M.R3Steps(); }

  lemma R4Good1()
    ensures M.R4(heldTo := ["SPD-1", "AP-1"])
  {}

  lemma R4Broken1()
    ensures !M.R4(heldTo := ["SPD-1"])
  {}

  lemma R4Broken2()
    ensures !M.R4(heldTo := ["AP-1"])
  {}

  lemma R4Broken3()
    ensures !M.R4(heldTo := [])
  {}

  lemma R5Good1()
    ensures M.R5(recorded := "sha256 9f86d081", current := "sha256 9f86d081")
  {}

  lemma R5Broken1()
    ensures !M.R5(recorded := "sha256 9f86d081", current := "sha256 60303ae2")
  {}

  lemma R7Good1()
    ensures M.R7(said := ["Every test MUST pass."], rules := ["It MUST run."])
  { M.R7Steps(); }

  lemma R7Good2()
    ensures M.R7(said := [], rules := ["It MUST run."])
  { M.R7Steps(); }

  lemma R7Broken1()
    ensures !M.R7(said := ["Every test MUST pass.", "It MUST run."], rules := ["It MUST run."])
  { M.R7Steps(); }

  lemma R8Good1()
    ensures M.R8(cited := ["AP-2-4"], inUse := ["AP-2-4", "AP-2-5"])
  { M.R8Steps(); }

  lemma R8Good2()
    ensures M.R8(cited := [], inUse := ["AP-2-4"])
  { M.R8Steps(); }

  lemma R8Broken1()
    ensures !M.R8(cited := ["AP-2-4", "AP-2-40"], inUse := ["AP-2-4", "AP-2-5"])
  { M.R8Steps(); }

  lemma R8Broken2()
    ensures !M.R8(cited := ["AP-2-4"], inUse := [])
  { M.R8Steps(); }
}
