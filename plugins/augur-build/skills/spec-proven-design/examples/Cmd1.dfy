// The model of CMD-1, "A command and its skill". R<n> is rule CMD-1-<n>. Rule 3 has
// no predicate: only a person can check it.

module CMD1 {
  predicate R1(command: string, skill: string) { command == skill }

  predicate R2(hint: string) { exists k :: 0 <= k < |hint| && HelpAt(hint, k) }

  predicate HelpAt(s: string, k: nat) { k + 4 <= |s| && s[k..k + 4] == "help" }

  // The steps the prover needs for the examples: where "help" is in the good one, and that no
  // place in the broken one starts with an "h".
  lemma R2Steps()
    ensures R2("[status | help]") && !R2("[status]")
  {
    assert HelpAt("[status | help]", 10);
    var broken := "[status]";
    forall k | 0 <= k < |broken| ensures !HelpAt(broken, k)
    {
      if HelpAt(broken, k) { assert broken[k..k + 4][0] == broken[k] == 'h'; }
    }
  }
}
