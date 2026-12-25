---
id: AP-2
version: 2026.12.2
updated_at: 2026-12-24T20:07:31Z
status: approved
approved_by: person
depends_on:
---

# AP-2: The marketplace

The marketplace is one file, `.claude-plugin/marketplace.json`: who publishes it, and one entry for each plugin. It stays small, and each plugin's own facts live in that plugin's `plugin.json`.

What Claude Code reads from the file is on its [marketplace reference](https://code.claude.com/docs/en/plugins/marketplace-reference.md), read 2026-12-24. An **entry** is one object in the file's `plugins` list. A **plugin folder** is a folder directly in `plugins/`.

## Rules

### AP-2-1 The marketplace says what it is and whose it is

The marketplace file MUST have the fields `name`, `description`, `owner` and `plugins`.

- **Applies to:** the top level of the marketplace file.
- **Reason:** Claude Code requires three of them, and shows the description to whoever is deciding whether to add the marketplace.
- **Proof:** the four fields are there.
- **Review:** that the description still fits what the marketplace holds.

```json
{
  "good": { "fields": ["name", "description", "owner", "plugins"] },
  "broken": { "fields": ["name", "owner", "plugins"] }
}
```

The [top-level fields](https://code.claude.com/docs/en/plugins/marketplace-reference.md#top-level-fields) say that `name`, `owner` and `plugins` are required. Requiring the description is ours.

### AP-2-2 The marketplace is named augur

The marketplace's name MUST be `augur`.

- **Applies to:** the marketplace file's `name`.
- **Reason:** users type it to install a plugin, as in `augur-build@augur`, so another name breaks every instruction already given.
- **Proof:** the name, letter for letter.
- **Review:** Nothing.

```json
{
  "good": { "name": "augur" },
  "broken": { "name": "augur-plugins" }
}
```

### AP-2-3 The owner can be reached

The marketplace's owner MUST have a `name`, an `email` and a `url`.

- **Applies to:** the marketplace file's `owner`.
- **Reason:** a person who was sent a plugin needs to see who stands behind it and how to ask.
- **Proof:** the three fields are there.
- **Review:** that the address is read and the link opens.

```json
{
  "good": { "fields": ["name", "email", "url"] },
  "broken": { "fields": ["name", "email"] }
}
```

Claude Code requires only the owner's `name` ([top-level fields](https://code.claude.com/docs/en/plugins/marketplace-reference.md#top-level-fields)). Requiring the `email` and the `url` is ours.

### AP-2-4 The marketplace file holds no other field

The marketplace file MUST NOT have a field other than `name`, `description`, `owner`, `plugins`, `renames` and `forceRemoveDeletedPlugins`.

- **Applies to:** the top level of the marketplace file.
- **Reason:** each plugin has its own version, so one here would mean nothing, and Claude Code ignores a field it does not know, so a misspelt one is never noticed.
- **Proof:** every field is one of the six.
- **Review:** Nothing.
- **Broken case:** `AVersionHasNoPlace`

```json
{
  "good": { "fields": ["name", "description", "owner", "plugins"] },
  "broken": { "fields": ["name", "description", "owner", "plugins", "version"] }
}
```

`renames` is for a plugin that gets a new name, and `forceRemoveDeletedPlugins` for one that is taken away: see [the marketplace reference](https://code.claude.com/docs/en/plugins/marketplace-reference.md#top-level-fields).

This list is ours, and shorter than Claude Code's, which also accepts:

- `$schema`, which only helps an editor;
- `allowCrossMarketplaceDependenciesOn`, for a plugin that depends on another marketplace's, which none here does;
- `metadata`, whose `pluginRoot` would shorten each `source` and saves nothing here;
- `version`, for the reason above.

### AP-2-5 An entry holds only what plugin.json cannot

An entry MUST NOT have a field other than `name`, `source`, `category` and `tags`.

- **Applies to:** every entry.
- **Reason:** users see the entry's value where both files set a display field, so a copy here hides the plugin's own text as soon as the two differ.
- **Proof:** every field is one of the four.
- **Review:** Nothing.
- **Broken case:** `AVersionHasNoPlace`

```json
{
  "good": { "fields": ["name", "source", "category", "tags"] },
  "broken": { "fields": ["name", "source", "description"] }
}
```

- [Display fields](https://code.claude.com/docs/en/plugins/marketplace-reference.md#display-fields) says which value users see. For `version` it is the other way round: `plugin.json` wins.
- `engines` does the most harm. Claude Code 2.0.15 to 2.1.75 "reject the whole `marketplace.json` when any entry has the field" ([plugin entries](https://code.claude.com/docs/en/plugins/marketplace-reference.md#plugin-entries)).

### AP-2-6 A plugin's source is its folder

An entry's `source` MUST be `./plugins/` followed by the entry's name.

- **Applies to:** every entry.
- **Reason:** the name a user installs then leads straight to the folder, and what is installed is what this repo checked.
- **Proof:** the whole text of the source.
- **Review:** Nothing.

```json
{
  "good": { "name": "augur-api", "source": "./plugins/augur-api" },
  "broken": { "name": "augur-api", "source": "./plugins/augur-build" }
}
```

A source that is an object, such as a GitHub repository, is given as its JSON text, so it does not meet the rule.

### AP-2-7 The marketplace lists the plugins there are

The names of the entries MUST be the names of the plugin folders.

- **Applies to:** every entry and every plugin folder, both ways.
- **Reason:** a folder that is not listed reaches nobody, and an entry with no folder fails when a user installs it.
- **Proof:** each name listed is a folder, and each folder is listed.
- **Review:** Nothing.
- **Broken case:** `BothWaysAreFound`

```json
{
  "good": { "listed": ["augur-api", "augur-build"], "folders": ["augur-build", "augur-api"] },
  "broken": { "listed": ["augur-api"], "folders": ["augur-api", "augur-build"] }
}
```

The order is free. `claude plugin validate` refuses a name that is listed twice ([validation messages](https://code.claude.com/docs/en/plugins/marketplace-reference.md#validation-messages)).

### AP-2-8 A plugin has a common category

An entry's `category` SHOULD be one of `automation`, `database`, `deployment`, `design`, `development`, `monitoring`, `productivity` and `security`.

- **Applies to:** every entry.
- **Reason:** a list that is grouped by category puts the plugin beside others like it.
- **Proof:** the category is one of the eight; an entry with none does not meet the rule.
- **Review:** that the category fits the plugin.

```json
{
  "good": { "category": "productivity" },
  "broken": { "category": "erp" }
}
```

Claude Code takes any text. The eight are among those in [Anthropic's own marketplace](https://github.com/anthropics/claude-plugins-official/blob/main/.claude-plugin/marketplace.json), which on 2026-12-24 also used `learning`, `location`, `math`, `migration` and `testing`.

### AP-2-9 A mod or a language server is tagged claude-code-only

An entry MUST have the tag `claude-code-only` when its plugin is a mod or has a language server.

- **Applies to:** every entry whose plugin folder exists. A **mod** is a plugin whose `hooks/hooks.json` has the field `modules`.
- **Reason:** both are for Claude Code alone, so without the tag a user installs a plugin that does nothing in chat or Cowork.
- **Proof:** the tag is there when `hooks/hooks.json` has the field `modules`, when the plugin has an `.lsp.json` file, and when its `plugin.json` has the field `lspServers`.
- **Review:** the tag on any other plugin: that it is there when the plugin is of use only in Claude Code, and not there when it works elsewhere.
- **Broken case:** `AModOrServerNeedsTheTag`

```json
{
  "good": { "tags": ["claude-code-only", "mod"], "files": ["hooks"], "fields": ["name"], "hooks": ["modules"] },
  "broken": { "tags": ["mod"], "files": ["hooks"], "fields": ["name"], "hooks": ["modules"] }
}
```

`files` are the names at the top of the plugin's folder, `fields` those in its `plugin.json`, and `hooks` those in its `hooks/hooks.json`.

Ordinary hooks do not decide the tag, because Cowork loads them. Read 2026-12-24 on [plugin feature support across platforms](https://claude.com/docs/plugins/platform-support): Cowork loads hooks, chat ignores them except in a conversation with the unified Claude experience, both ignore language servers, and Anthropic's directory lists a mod for Claude Code.

## What this spec does not cover

- What is inside a plugin's folder, its `plugin.json` included.
- What `claude plugin validate` already refuses, such as a file that is not JSON or a reserved name. This repo runs it too.
- How a plugin is renamed or taken away.
