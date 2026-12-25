---
id: AP-5
version: 2026.12.2
updated_at: 2026-12-24T23:24:48Z
status: approved
approved_by: person
depends_on:
---

# AP-5: The wiki and the README

The **wiki** explains how this marketplace is built and why, for the people and agents who build it. The root **README** is the short guide for the people who use it. This spec says what both hold, and a **page** is either of them: the README, or a Markdown file of the wiki.

The pages that a rule links were read on 2026-12-24.

The wiki is a repo of its own. Where it is not beside this one, as in CI, only the README is checked, and the checker says so.

## What the wiki is

- **Context.** An agent can load the whole wiki at the start of a session, so that it and the people it works with share one account of the project. The wiki is therefore small, and it says each thing once (AP-5-5, AP-5-6, AP-5-11 to AP-5-13).
- **This project's half of the commands.** A skill holds the way that any project ships, checks or tracks its work. The wiki says how this project does it, in settings that the skill reads and in steps for people (AP-5-7 to AP-5-10).
- **Not the rules.** The rules are in the specs, and a page gives a rule by its id (AP-1-7, AP-1-8, AP-5-3).

A **setting** is an HTML comment on a page, `<!-- repo-merge: squash -->`: a skill's name, a key and a value. These are the pages that commands read their settings or steps from:

| Page | Read by |
|------|---------|
| `Deployment` | `/repo`: how work is merged, released and put on staging. `/code` and `/wip` read its branch |
| `Development` | `/code quality` and `/code model`: the checks, and where the models are. `/wip`: its folder and its times |
| `Testing` | `/code verify`: the checklist, the local server and the page speed |
| `Home` | `/wiki`: the token budget, the required pages, the branch and the index |
| `Wiki-Maintenance` | `/wiki`: steps of the project's own, where it has any |

The conventions come from the [`wiki` skill](https://github.com/simpleapps-com/augur-plugins/blob/main/plugins/augur-build/skills/wiki/references/conventions.md), for any project. This spec holds this project's wiki to them.

## Rules

### AP-5-1 A link of ours leads somewhere

A link to a page, a heading or a file of ours MUST lead to one that exists.

- **Applies to:** every link on a page to a wiki page, to a heading on a page, or to a file or folder of this repo on its `main` branch. What is inside a code block or between backticks is an example. A link to an issue or to another site is not one of ours.
- **Reason:** pages explain a thing once and link to it, so a link that leads nowhere leaves the reader without the explanation.
- **Proof:** each link's target is, letter for letter, among the pages, headings and files that are there.
- **Review:** that the target says what the link promises, and the heading of a file that is not a page.
- **Broken case:** `ADeadLinkIsFound`

```json
{
  "good": {
    "linked": ["Plugin-Format#versioning", "specs/AP-2.md"],
    "there": ["Plugin-Format", "Plugin-Format#versioning", "specs/AP-2.md"]
  },
  "broken": {
    "linked": ["Plugin-Format#versions"],
    "there": ["Plugin-Format", "Plugin-Format#versioning"]
  }
}
```

`Plugin-Format#versioning` is the heading "Versioning" on the page `Plugin-Format`. How a heading becomes the part after `#`: [section links](https://docs.github.com/en/get-started/writing-on-github/getting-started-with-writing-and-formatting-on-github/basic-writing-and-formatting-syntax#section-links). In a wiki link with its own text, the text comes first, `[[text|Page]]`, as our published pages show (seen in use, 2026-12-24); GitHub's page on [adding links](https://docs.github.com/en/communities/documenting-your-project-with-wikis/editing-wiki-content#adding-links) gives the other order, for MediaWiki pages. Files are looked for in this copy of the repo, so a link to a file that is new works for readers once the file is on `main`.

### AP-5-2 The sidebar and Home list every page

The wiki's sidebar and its `Home` MUST each link every page of the wiki.

- **Applies to:** every Markdown file of the wiki whose name does not start with `_`. `Home` need not link itself.
- **Reason:** a reader has the sidebar on every page, and `CLAUDE.md` sends an agent to these two and to no other page (AP-6-2), so a page left out of them is not found.
- **Proof:** each page's name is among the pages that `_Sidebar.md` links, and among those that `Home.md` links.
- **Review:** that the order helps a reader, and that `Home` says what each page holds.
- **Broken case:** `APageLeftOutIsFound`

```json
{
  "good": { "pages": ["Home", "Mods"], "listed": ["Home", "Mods"] },
  "broken": { "pages": ["Home", "Mods", "Proofs"], "listed": ["Home", "Mods"] }
}
```

GitHub shows the file `_Sidebar.md` as the sidebar ([creating a footer or sidebar locally](https://docs.github.com/en/communities/documenting-your-project-with-wikis/creating-a-footer-or-sidebar-for-your-wiki#creating-a-footer-or-sidebar-locally)).

### AP-5-3 A page gains no rules

A page MUST NOT hold more rule words than its number in `specs/rule-words.json`.

- **Applies to:** every page. The rule words are the key words of RFC 2119 in capitals, outside code blocks and backticks. `MUST NOT` counts as one word. A page that is not in the file has the number 0.
- **Reason:** a new rule goes in a spec, where it has an id and is checked. The rules that pages held before the specs stay until a spec takes them, and the number shows that there are no new ones.
- **Proof:** the count is no more than the number.
- **Review:** a rule written without a rule word, and why a number went up: the owner agrees to that. When a page loses a rule, its number goes down with it.

```json
{
  "good": { "words": 4, "recorded": 4 },
  "broken": { "words": 5, "recorded": 4 }
}
```

The key words: [RFC 2119](https://www.rfc-editor.org/rfc/rfc2119).

### AP-5-4 The wiki holds nothing private

A page of the wiki MUST NOT hold anything private.

- **Applies to:** client names, site ids, project ids, credentials and internal host names, in the text, the examples and the commit messages.
- **Reason:** the wiki is public, and its history keeps what a later edit removes.
- **Review:** every change, before it is synced. No hook looks at the wiki: `scripts/check-banned-strings.sh` runs on this repo's own commits and pushes, the README included.

```json
{
  "good": { "note": "A client's site showed no prices." },
  "broken": { "note": "The client's name, and the id of its site." }
}
```

The wiki of a public repo is public ([about wikis](https://docs.github.com/en/communities/documenting-your-project-with-wikis/about-wikis)), and every change to it is a commit that can be viewed ([history](https://docs.github.com/en/communities/documenting-your-project-with-wikis/viewing-a-wikis-history-of-changes)).

### AP-5-5 The wiki fits its token budget

The whole wiki MUST fit its token budget.

- **Applies to:** every Markdown file of the wiki together. The budget is `wiki-token-budget` on `Home`, or else the `wiki` skill's default.
- **Reason:** an agent loads the whole wiki beside its work, and people have to read it and keep it current. The budget is a limit on what is written, not a measure of what an agent can hold.
- **Proof:** the wiki's words, at 1.3 tokens a word, come to no more than the budget.
- **Review:** what to cut. The 1.3 is the team's rough figure, so the count is an estimate.

```json
{
  "good": { "words": 15000, "budget": 20000 },
  "broken": { "words": 15724, "budget": 20000 }
}
```

### AP-5-6 A raised budget says why

A token budget above the default MUST have its reason beside it.

- **Applies to:** `wiki-token-budget-reason` on `Home`. The owner names the number and gives the reason; an agent does not raise the budget by itself.
- **Reason:** a project may need a larger wiki, and the reason lets the next person ask whether it still does.
- **Proof:** the budget is no more than the default, or the reason is not blank.
- **Review:** that the number and the reason are the owner's.
- **Broken case:** `ARaiseWithNoReasonIsFound`

```json
{
  "good": { "budget": 25000, "usual": 20000, "reason": "A large integration catalogue needs the room" },
  "broken": { "budget": 25000, "usual": 20000, "reason": "" }
}
```

### AP-5-7 The required pages are there

The wiki MUST have every required page.

- **Applies to:** `Home` and `_Sidebar`, and the pages that `wiki-required-pages` on `Home` names, or else the `wiki` skill's default: `Deployment` and `Testing`.
- **Reason:** readers and commands look for these pages by name. `Deployment` says how this project ships, and `Testing` says what to check before it does.
- **Proof:** each required name is among the names of the pages.
- **Review:** that each page does its job.
- **Broken case:** `AMissingPageIsFound`

```json
{
  "good": {
    "required": ["Home", "_Sidebar", "Deployment", "Testing"],
    "names": ["Deployment", "Home", "Mods", "Testing", "_Sidebar"]
  },
  "broken": {
    "required": ["Home", "_Sidebar", "Deployment", "Testing"],
    "names": ["Deployment", "Home", "_Sidebar"]
  }
}
```

### AP-5-8 A setting is one its skill reads

A setting MUST be one that its skill reads from that page, given once.

- **Applies to:** every setting on a page of the wiki, outside code blocks and backticks.
- **Reason:** a skill uses its default for a setting that is misspelled or on another page, and the first of two, so the project gets something other than what its page says.
- **Proof:** each setting, with its page, is among those that the skills' own tables list, and no two are the same.
- **Review:** the values. Each skill says which it takes.
- **Broken case:** `AnUnknownSettingIsFound`

```json
{
  "good": {
    "settings": ["Deployment repo-merge", "Development code-checks"],
    "known": ["Deployment repo-merge", "Deployment repo-release", "Development code-checks"]
  },
  "broken": {
    "settings": ["Development repo-merge"],
    "known": ["Deployment repo-merge", "Development code-checks"]
  }
}
```

### AP-5-9 The wiki says how this project ships

The wiki MUST set `repo-release` and `repo-deploy` on `Deployment`, and `code-checks` on `Development`.

- **Applies to:** the three settings a command cannot take a default for without guessing: how a release is made, whether there is a staging deploy (`none` where there is not), and which checks run.
- **Reason:** `/repo publish` and `/repo deploy` stop where theirs is missing, and `/code quality` looks for scripts that may not be all of the checks.
- **Proof:** the three are among the settings.
- **Review:** that the values are this project's.

```json
{
  "good": {
    "settings": ["Deployment repo-release", "Deployment repo-deploy", "Development code-checks"]
  },
  "broken": { "settings": ["Deployment repo-release", "Development code-checks"] }
}
```

### AP-5-10 The steps and the settings agree

The steps that a page gives for people MUST say the same as its settings.

- **Applies to:** `Deployment`, `Development` and `Testing`.
- **Reason:** a person follows the steps and a command follows the settings, so a difference gives one project two ways to ship.
- **Review:** both, whenever one of them changes.

```json
{
  "good": { "setting": "repo-merge: squash", "step": "Merge the pull request with a squash." },
  "broken": { "setting": "repo-merge: squash", "step": "Leave the pull request for a reviewer to merge." }
}
```

### AP-5-11 A thing is explained once

A page MUST NOT explain what another page explains: it links to it, in the sentence that mentions it.

- **Applies to:** every page of the wiki.
- **Reason:** two explanations drift apart, and an agent that loads the whole wiki reads both.
- **Review:** each new explanation, against the other pages.

```json
{
  "good": { "text": "Each plugin has its own version; see [[versioning|Plugin-Format#versioning]]." },
  "broken": { "text": "A second full account of how versions work, on another page." }
}
```

### AP-5-12 The wiki explains, and the code shows

A page SHOULD give the process and the principle, and link to the file that shows it.

- **Applies to:** every page of the wiki. A command to run is one to three lines.
- **Reason:** code that is copied to a page goes out of date, and a link to the file does not.
- **Review:** each code block and each long list.

```json
{
  "good": { "text": "Every decision is a proved function; `scripts/rules.ts` shows one." },
  "broken": { "text": "The whole function, pasted." }
}
```

### AP-5-13 The wiki says how things are

A page MUST say how the project is now, not how it was or will be.

- **Applies to:** every page of the wiki. A decision keeps its date and its reason.
- **Reason:** an agent takes the wiki as true, and acts on a plan or on an old state as if it were the present. Git keeps the history, and issues hold the plans.
- **Review:** the pages that a change touches, against the code.

```json
{
  "good": { "text": "Each plugin is released on its own." },
  "broken": { "text": "Plugins will be released on their own once the migration is done." }
}
```

## What this spec does not cover

- The agent's instructions, `.claude/rules/`, `CLAUDE.md` and `AGENTS.md`: AP-6.
- What a command does with a setting, and that text on a page approves nothing. Each skill says so.
- The sections of a `Wiki-Maintenance` page. This wiki has none; the `wiki` skill says how one is written.
- A plugin's own README: AP-3-8, AP-3-10 and AP-3-18.
- How to write well. That is the `writing-style` skill's.