// The model of CMD-1, "A command and its skill". R<n> is rule CMD-1-<n>.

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

  predicate R3(skill: string) { exists k :: 0 <= k < |skill| && UseWhenAt(skill, k) }

  predicate UseWhenAt(s: string, k: nat) { k + 8 <= |s| && s[k..k + 8] == "Use when" }

  // The same for rule 3: no place in the broken example starts with a "U".
  lemma R3Steps()
    ensures R3("Ships code. Use when asked to.") && !R3("Ships code.")
  {
    assert UseWhenAt("Ships code. Use when asked to.", 12);
    var broken := "Ships code.";
    forall k | 0 <= k < |broken| ensures !UseWhenAt(broken, k)
    {
      if UseWhenAt(broken, k) { assert broken[k..k + 8][0] == broken[k] == 'U'; }
    }
  }
}
