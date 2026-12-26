// The model of AP-4, "A skill and its command" (specs/AP-4.md; GH109 c2). R<n> is rule AP-4-<n>,
// over the facts `scripts/skill-facts.ts` reads; its parameters are the keys of the rule's JSON
// examples. Two things are
// generated from this file (`pnpm run specs`): the examples' lemmas, Ap4Examples.dfy, and the
// JavaScript the checker calls, specs/ap4.cjs. The form of a name is augur-formal's.

include "Library.dfy"

module AP4 {
  import Forms = AugurFormal.TextForms
  import U = AugurFormal.Utils

  // ---------------------------------------------------------------- the frontmatter

  const SkillFields: seq<string> :=
    ["name", "description", "license", "compatibility", "metadata", "allowed-tools"]

  predicate R1(fields: seq<string>)
  {
    "name" in fields && "description" in fields && forall f :: f in fields ==> f in SkillFields
  }

  // One field claude.ai refuses is enough, whatever the others are.
  lemma ARefusedFieldIsFound(field: string, fields: seq<string>)
    requires field in fields && field !in SkillFields
    ensures !R1(fields)
  {
  }

  predicate R2(name: string, folder: string) { name == folder }

  predicate R3(name: string) { 1 <= |name| <= 64 && Forms.IsHyphenSlug(name) }

  predicate R4(name: string)
  {
    !U.IncludesFrom(name, "anthropic", 0) && !U.IncludesFrom(name, "claude", 0)
  }

  // A reserved word is found wherever it stands in the name.
  lemma AReservedWordIsFound(before: string, after: string)
    ensures !R4(before + "claude" + after) && !R4(before + "anthropic" + after)
  {
    var a := before + "claude" + after;
    var b := before + "anthropic" + after;
    assert a[|before|..|before| + 6] == "claude" && U.StartsWithAt(a, "claude", |before|);
    assert b[|before|..|before| + 9] == "anthropic" && U.StartsWithAt(b, "anthropic", |before|);
  }

  predicate R5(characters: int) { 1 <= characters <= 1024 }

  predicate R6(description: string) { '<' !in description && '>' !in description }

  // ---------------------------------------------------------------- the size of the body

  // Anthropic's glossary: a token is about 3.5 characters on older models, and newer ones make
  // about 30% more tokens of the same text. So 5,000 tokens are about 5,000 * 3.5 / 1.3 characters.
  predicate R7(lines: int, characters: int) { lines < 500 && characters * 13 < 5000 * 35 }

  // ---------------------------------------------------------------- the files

  predicate R8(references: seq<string>, named: seq<string>)
  {
    forall f :: f in references ==> f in named
  }

  predicate R9(linked: seq<string>, files: seq<string>) { forall f :: f in linked ==> f in files }

  lemma ABrokenLinkIsFound(file: string, linked: seq<string>, files: seq<string>)
    requires file in linked && file !in files
    ensures !R9(linked, files)
  {
  }

  predicate R10(lines: int, headings: seq<string>)
  {
    lines <= 100 || (|headings| > 0 && headings[0] == "Contents")
  }

  predicate R11(words: seq<string>) { forall w :: w in words ==> !U.StartsWithAt(w, "mcp__", 0) }

  // ---------------------------------------------------------------- shared blocks

  predicate R12(blocks: seq<string>) { "help" in blocks }

  predicate R13(copies: seq<string>) { forall k :: 0 <= k < |copies| ==> copies[k] == copies[0] }

  // Two copies that differ are found, wherever they stand.
  lemma ACopyThatDiffersIsFound(copies: seq<string>, i: nat, j: nat)
    requires i < |copies| && j < |copies| && copies[i] != copies[j]
    ensures !R13(copies)
  {
  }

  predicate R14(marks: int, blocks: int) { marks == 2 * blocks }

  // `changes` is what the list says of the skill: "yes", "no", or "unlisted".
  predicate R19(changes: string, blocks: seq<string>) { changes == "no" || "live-data" in blocks }

  // Only a plain "no" frees a skill from the block.
  lemma ASkillLeftOffTheListIsFound(changes: string, blocks: seq<string>)
    requires changes != "no" && "live-data" !in blocks
    ensures !R19(changes, blocks)
  {
  }

  predicate R20(headings: seq<string>) { "Where it runs" in headings }

  // ---------------------------------------------------------------- the command

  predicate R15(command: string, skills: seq<string>) { command in skills }

  predicate R16(command: string, skill: string) { command == skill }

  predicate R17(hint: string)
  {
    U.IncludesFrom(hint, " | help]", 0) || U.IncludesFrom(hint, "[help]", 0)
  }

  predicate R18(command: string, named: seq<string>, placeholders: seq<string>)
  {
    command in named && (forall n :: n in named ==> n == command) && "$ARGUMENTS" in placeholders
  }

  // A command that hands over to another skill as well is found.
  lemma AnotherSkillIsFound(command: string, other: string, named: seq<string>, placeholders: seq<string>)
    requires other in named && other != command
    ensures !R18(command, named, placeholders)
  {
  }

  // ---------------------------------------------------------------- the proof of each rule
  // `R<n>Steps` proves that rule's examples, where the prover needs a step named.

  lemma R1Steps()
    ensures R1(["name", "description", "license"]) && R1(["name", "description"])
    ensures R1(["name", "description", "license", "compatibility", "metadata", "allowed-tools"])
    ensures !R1(["name", "description", "argument-hint"]) && !R1(["name"]) && !R1([])
  {
    assert SkillFields[0] == "name" && SkillFields[1] == "description" && SkillFields[2] == "license";
    assert ["name", "description"][0] == "name" && ["name", "description"][1] == "description";
    assert ["name", "description", "license"][0] == "name";
    assert ["name", "description", "license"][1] == "description";
    assert SkillFields == ["name", "description", "license", "compatibility", "metadata", "allowed-tools"];
    assert ["name", "description", "argument-hint"][2] == "argument-hint";
    assert "argument-hint" !in SkillFields;
    assert "description" !in ["name"];
  }

  lemma R3Steps()
    ensures R3("aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa")
    ensures !R3("code--docs")
  {
    var longest := "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa";
    // The prover reads a literal from its end, and not 64 letters deep: each step rests on the last.
    var sixteen := "aaaaaaaaaaaaaaaa";
    var thirtyTwo := "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa";
    var fortyEight := "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa";
    assert |sixteen| == 16 && |thirtyTwo| == 32 && |fortyEight| == 48 && |longest| == 64;
    assert forall k :: 0 <= k < 16 ==> sixteen[k] == 'a';
    assert forall k :: 0 <= k < 32 ==> thirtyTwo[k] == 'a';
    assert forall k :: 0 <= k < 48 ==> fortyEight[k] == 'a';
    assert forall k :: 0 <= k < 64 ==> longest[k] == 'a';
    var doubled := "code--docs";
    assert doubled[4] == '-' && doubled[4 + 1] == '-';
  }

  // A name holds neither word when "cl" and "a", which the words start with, are nowhere that the
  // whole word would still fit.
  lemma NoReservedWord(name: string)
    requires forall k :: 0 <= k <= |name| - 6 ==> name[k] != 'c' || name[k + 1] != 'l'
    requires forall k :: 0 <= k <= |name| - 9 ==> name[k] != 'a'
    ensures R4(name)
  {
    forall k | 0 <= k <= |name|
      ensures !U.StartsWithAt(name, "claude", k) && !U.StartsWithAt(name, "anthropic", k)
    {
      if k + 6 <= |name| {
        var here := name[k..k + 6];
        assert here[0] == name[k] && here[1] == name[k + 1];
        assert "claude"[0] == 'c' && "claude"[1] == 'l';
      }
      if k + 9 <= |name| {
        var here := name[k..k + 9];
        assert here[0] == name[k] && "anthropic"[0] == 'a';
      }
    }
  }

  lemma R4Steps()
    ensures R4("code-docs") && R4("claud") && !R4("claude-tools") && !R4("my-anthropic-helper")
  {
    NoReservedWord("code-docs");
    NoReservedWord("claud");
    AReservedWordIsFound("", "-tools");
    assert "" + "claude" + "-tools" == "claude-tools";
    AReservedWordIsFound("my-", "-helper");
    assert "my-" + "anthropic" + "-helper" == "my-anthropic-helper";
  }

  lemma R6Steps()
    ensures !R6("Reads clones/<name>.") && !R6("<") && !R6(">")
  {
    assert "Reads clones/<name>."[13] == '<';
    assert "<"[0] == '<';
    assert ">"[0] == '>';
  }

  lemma R9Steps()
    ensures !R9(["references/audits.md"], ["SKILL.md", "references/audit.md"])
  {
    var file := "references/audits.md";
    assert |file| != |"references/audit.md"| && |file| != |"SKILL.md"|;
    ABrokenLinkIsFound(file, [file], ["SKILL.md", "references/audit.md"]) by { assert [file][0] == file; }
  }

  lemma R8Steps()
    ensures !R8(["references/audit.md", "references/write.md"], ["references/audit.md"])
  {
    var two := ["references/audit.md", "references/write.md"];
    var write := "references/write.md";
    var audit := "references/audit.md";
    assert write[11] == 'w' && audit[11] == 'a';
    assert write != audit;
    assert two[1] == write && write in two && write !in [audit];
  }

  lemma R11Steps()
    ensures R11(["__init__"]) && R11([])
    ensures !R11(["mcp__claude_ai_Example__list"]) && !R11(["__init__", "mcp__plugin_example__list"])
  {
    assert "__init__"[0..5][0] != "mcp__"[0];
    var one := "mcp__claude_ai_Example__list";
    var two := "mcp__plugin_example__list";
    assert one[0..5] == "mcp__" && U.StartsWithAt(one, "mcp__", 0);
    assert two[0..5] == "mcp__" && U.StartsWithAt(two, "mcp__", 0);
    assert [one][0] == one && one in [one];
    assert ["__init__", two][1] == two && two in ["__init__", two];
  }

  lemma R17Steps()
    ensures R17("[write | audit | help]") && R17("[help]") && R17("[load | help] [...]")
    ensures !R17("[write | audit]") && !R17("") && !R17("[helper]")
  {
    assert "[write | audit | help]"[14..22] == " | help]";
    assert U.StartsWithAt("[write | audit | help]", " | help]", 14);
    assert "[help]"[0..6] == "[help]" && U.StartsWithAt("[help]", "[help]", 0);
    assert "[load | help] [...]"[5..13] == " | help]";
    assert U.StartsWithAt("[load | help] [...]", " | help]", 5);
    NoHelp("[write | audit]");
    NoHelp("");
    NoHelp("[helper]");
  }

  // Both forms end in "p]": a text without it lists no help.
  lemma NoHelp(hint: string)
    requires forall k :: 0 <= k < |hint| - 1 ==> hint[k] != 'p' || hint[k + 1] != ']'
    ensures !R17(hint)
  {
    forall k | 0 <= k <= |hint|
      ensures !U.StartsWithAt(hint, " | help]", k) && !U.StartsWithAt(hint, "[help]", k)
    {
      if k + 8 <= |hint| {
        var here := hint[k..k + 8];
        assert here[6] == hint[k + 6] && here[7] == hint[k + 6 + 1];
        assert " | help]"[6] == 'p' && " | help]"[7] == ']';
      }
      if k + 6 <= |hint| {
        var here := hint[k..k + 6];
        assert here[4] == hint[k + 4] && here[5] == hint[k + 4 + 1];
        assert "[help]"[4] == 'p' && "[help]"[5] == ']';
      }
    }
  }

  lemma R13Steps()
    ensures !R13(["a1", "a1", "b2"])
  {
    ACopyThatDiffersIsFound(["a1", "a1", "b2"], 0, 2);
  }

  lemma R19Steps()
    ensures R19("yes", ["help", "live-data"]) && R19("no", ["help"])
    ensures !R19("yes", ["help"]) && !R19("unlisted", ["help"]) && !R19("", [])
  {
    assert ["help", "live-data"][1] == "live-data";
    assert "help"[0] != "live-data"[0];
  }

  lemma R20Steps()
    ensures R20(["Where it runs", "Steps"])
    ensures !R20(["Steps", "Help"]) && !R20([]) && !R20(["Where it Runs"])
  {
    assert ["Where it runs", "Steps"][0] == "Where it runs";
    assert "Steps"[0] != "Where it runs"[0] && "Help"[0] != "Where it runs"[0];
    assert "Where it Runs"[9] != "Where it runs"[9];
  }

  lemma R18Steps()
    ensures R18("launcher", ["launcher"], ["$ARGUMENTS"])
    ensures !R18("launcher", ["launcher", "repo"], ["$ARGUMENTS"])
    ensures !R18("launcher", ["launcher"], []) && !R18("launcher", [], ["$ARGUMENTS"])
  {
    assert ["launcher"][0] == "launcher" && ["$ARGUMENTS"][0] == "$ARGUMENTS";
    AnotherSkillIsFound("launcher", "repo", ["launcher", "repo"], ["$ARGUMENTS"]) by {
      assert ["launcher", "repo"][1] == "repo";
    }
  }
}
