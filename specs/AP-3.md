---
id: AP-3
version: 2026.12.3
updated_at: 2026-12-26T18:02:30Z
status: approved
approved_by: person
depends_on: AP-2@2026.12.2
---

# AP-3: A plugin

A plugin is one folder in `plugins/`: its `plugin.json`, its README, and what it brings to Claude, which can be skills, commands, a connector, hooks or a language server. This spec says what that folder holds.

A **tagged** plugin is one whose entry in the marketplace has the tag `claude-code-only`; AP-2-9 says which must have it. A **connector** is one server in a plugin's `.mcp.json`. The pages of Anthropic's that a rule links were read on 2026-12-26.

## Rules

### AP-3-1 plugin.json has our nine fields

A plugin's `plugin.json` MUST have the fields `name`, `displayName`, `description`, `version`, `author`, `homepage`, `repository`, `license` and `keywords`.

- **Applies to:** every plugin folder. One with no `plugin.json`, or one that is not a JSON object, has no fields.
- **Reason:** Claude Code needs the name, updates on the version, and shows a person the other seven before they install.
- **Proof:** the nine fields are there.
- **Review:** that the description says what the plugin does and for whom.

```json
{
  "good": { "fields": ["name", "displayName", "description", "version", "author", "homepage", "repository", "license", "keywords"] },
  "broken": { "fields": ["name", "description", "version"] }
}
```

Claude Code requires only `name` ([fields](https://code.claude.com/docs/en/plugins/manifest-reference.md#fields)). Requiring the other eight is ours. What a person sees: [display fields](https://code.claude.com/docs/en/plugins/marketplace-reference.md#display-fields).

### AP-3-2 A plugin has its folder's name

The `name` in a plugin's `plugin.json` MUST be the name of its folder.

- **Applies to:** every plugin folder.
- **Reason:** a user installs by the name in the marketplace's entry and types the name in this file before a skill, so two names would have them type one and see the other. One folder name ties the two together.
- **Proof:** the two names, letter for letter.
- **Review:** Nothing.

```json
{
  "good": { "name": "augur-api", "folder": "augur-api" },
  "broken": { "name": "augur-apis", "folder": "augur-api" }
}
```

Anthropic says to [keep the entry name and the manifest name the same](https://code.claude.com/docs/en/plugins/create-marketplace.md#keep-the-entry-name-and-the-manifest-name-the-same).

### AP-3-3 A plugin has a CalVer version

A plugin's version MUST be a CalVer, `YYYY.M.N`.

- **Applies to:** the `version` in every `plugin.json`.
- **Reason:** users of Claude Code get a change only when this text changes, and one scheme shows at a glance which release is newer.
- **Proof:** the form of the version.
- **Review:** Nothing.

```json
{
  "good": { "version": "2026.12.4" },
  "broken": { "version": "2026.13.1" }
}
```

Claude Code does not check the form ([version](https://code.claude.com/docs/en/plugins/manifest-reference.md#version)).

### AP-3-4 A plugin is published by SimpleApps

A plugin MUST be published under SimpleApps' name, site, repository and license.

- **Applies to:** `author.name`, `homepage`, `repository` and `license` in every `plugin.json`.
- **Reason:** a person deciding whether to trust a plugin sees the same publisher on each.
- **Proof:** the four texts, letter for letter: `SimpleApps`, `https://www.simpleapps.com`, `https://github.com/simpleapps-com/augur-plugins` and `MIT`.
- **Review:** the author's `email` and `url`.

```json
{
  "good": {
    "author": "SimpleApps",
    "homepage": "https://www.simpleapps.com",
    "repository": "https://github.com/simpleapps-com/augur-plugins",
    "license": "MIT"
  },
  "broken": {
    "author": "SimpleApps",
    "homepage": "https://www.simpleapps.com",
    "repository": "https://github.com/simpleapps-com/augur-plugins",
    "license": "Apache-2.0"
  }
}
```

### AP-3-5 The privacy link is not in plugin.json

A plugin's `plugin.json` MUST NOT have the field `privacyPolicyUrl`.

- **Applies to:** every `plugin.json`.
- **Reason:** claude.ai strips it when it syncs the marketplace, and shows a warning on the plugin.
- **Proof:** the field is not there.
- **Review:** Nothing.
- **Broken case:** `ThePrivacyFieldIsFound`

```json
{
  "good": { "fields": ["name", "version"] },
  "broken": { "fields": ["name", "privacyPolicyUrl"] }
}
```

The warning was seen in use on claude.ai on 2026-11-22: "unrecognized key in plugin.json: 'privacyPolicyUrl' (stripped)". Claude Code knows the field ([directory listing fields](https://code.claude.com/docs/en/plugins/manifest-reference.md#directory-listing-fields)). A plugin with a connector links the policy in its README instead (AP-3-18), and `claude plugin validate --profile directory` takes it from there (seen with Claude Code 2.1.358).

### AP-3-6 Commands are named by path

The field `commands` in a plugin's `plugin.json` MUST be left out or hold only paths.

- **Applies to:** every `plugin.json`.
- **Reason:** claude.ai refuses the form that maps a name to a command.
- **Proof:** the field is absent, one text, or a list of texts.
- **Review:** Nothing.

```json
{
  "good": { "commands": "absent" },
  "broken": { "commands": "other" }
}
```

`commands` is what kind of value the field holds: `absent`, `text`, `texts` or `other`. The refusal was seen in use on claude.ai with augur-build 2026.11.10: "commands must be a string or list, not a dict". Claude Code takes all three forms ([commands](https://code.claude.com/docs/en/plugins/manifest-reference.md#commands)).

### AP-3-7 No plugin has a bin folder

A plugin MUST NOT have a `bin` folder at its top level.

- **Applies to:** every plugin folder, tagged ones included.
- **Reason:** claude.ai and Cowork refuse the whole plugin, not only the folder.
- **Proof:** no name at the top of the folder is `bin`.
- **Review:** Nothing.
- **Broken case:** `ABinFolderIsFound`

```json
{
  "good": { "files": ["README.md", "scripts", "skills"] },
  "broken": { "files": ["README.md", "bin", "skills"] }
}
```

[Plugin feature support](https://claude.com/docs/plugins/platform-support) says "Can't be installed" for both. Scripts go in `scripts/`, as Anthropic's page on [the bin directory](https://claude.com/docs/plugins/org-sync.md#keep-executables-out-of-the-top-level-bin-directory) says.

### AP-3-8 A plugin has a README

A plugin MUST have a `README.md`.

- **Applies to:** the top level of every plugin folder.
- **Reason:** it is where a user learns what the plugin does and how to install it, and Anthropic's directory shows it as the plugin's description.
- **Proof:** the file is there.
- **Review:** that it says what the plugin does, who it is for, how to install it and what it sends anywhere, in at least 40 words outside code blocks.

```json
{
  "good": { "files": ["README.md", "skills"] },
  "broken": { "files": ["skills"] }
}
```

The 40 words are the directory's ([README and license](https://claude.com/docs/plugins/pre-submission-checklist.md#readme-and-license)).

### AP-3-9 The description says when a plugin is for Claude Code only

A plugin's description MUST start with `Claude Code only.` when the plugin is tagged, and only then.

- **Applies to:** the `description` in every `plugin.json`.
- **Reason:** claude.ai lists the plugin like any other, and the description is what a person reads there before installing it.
- **Proof:** the first 17 characters of the description, against the tag.
- **Review:** Nothing.
- **Broken case:** `OneOfTheTwoIsRight`

```json
{
  "good": { "tags": ["claude-code-only"], "description": "Claude Code only. Two status lines." },
  "broken": { "tags": ["claude-code-only"], "description": "Two status lines." }
}
```

### AP-3-10 The README says when a plugin is for Claude Code only

The README of a tagged plugin MUST say **Claude Code only.** in bold.

- **Applies to:** every tagged plugin.
- **Reason:** the README is also read on the repository's own page, where neither the tag nor the description is shown.
- **Proof:** one of the texts in bold is `Claude Code only.`
- **Review:** that it stands near the top, and that the README says what happens on the other surfaces.

```json
{
  "good": { "tags": ["claude-code-only"], "bold": ["Claude Code only."] },
  "broken": { "tags": ["claude-code-only"], "bold": ["Install"] }
}
```

### AP-3-11 A Claude Code-only plugin stands alone

A tagged plugin MUST NOT have skills, commands or a connector.

- **Applies to:** every tagged plugin.
- **Reason:** a user on claude.ai would miss the skills, thinking the plugin is not for them, and a user in Claude Code could not turn the one off without the other.
- **Proof:** no name at the top of the folder is `skills`, `commands` or `.mcp.json`.
- **Review:** that no field of `plugin.json` names skills or commands kept in another folder.

```json
{
  "good": { "tags": ["claude-code-only"], "files": ["README.md", "hooks"] },
  "broken": { "tags": ["claude-code-only"], "files": ["README.md", "hooks", "skills"] }
}
```

### AP-3-12 Every other plugin has a part that chat loads

A plugin that is not tagged MUST have at least one of `skills`, `commands` and `.mcp.json`.

- **Applies to:** every plugin that is not tagged. Chat ignores agents, hooks, a server that runs on the user's computer, language servers, output styles, themes and `settings`.
- **Reason:** without one of the three, the plugin would install in chat and do nothing.
- **Proof:** one of the three is among the names at the top of the folder.
- **Review:** what the README promises, against what is left when the parts that chat ignores are taken away.
- **Broken case:** `APluginWithOnlyHooksIsFound`

```json
{
  "good": { "tags": ["erp"], "files": ["README.md", "hooks", "skills"] },
  "broken": { "tags": ["erp"], "files": ["README.md", "hooks"] }
}
```

What each surface loads: [plugin feature support](https://claude.com/docs/plugins/platform-support). It makes one exception: a conversation with the [unified Claude experience](https://support.claude.com/en/articles/16761823-claude-cowork-and-chat-are-one-claude) loads agents and hooks. That is being rolled out in stages, and on a Team or Enterprise plan it is there only where it is turned on, so a plugin does not count on it.

### AP-3-13 Connectors, hooks and servers have their own files

A plugin's `plugin.json` MUST NOT have the field `mcpServers`, `hooks` or `lspServers`.

- **Applies to:** every `plugin.json`.
- **Reason:** AP-3-14 to AP-3-23 look in `.mcp.json`, `hooks/hooks.json` and `.lsp.json`, so what is written elsewhere would be checked by none of them.
- **Proof:** none of the three fields is there.
- **Review:** Nothing.
- **Broken case:** `AnInlineConnectorIsFound`

```json
{
  "good": { "fields": ["name", "version"] },
  "broken": { "fields": ["name", "version", "mcpServers"] }
}
```

Claude Code takes all three fields ([fields](https://code.claude.com/docs/en/plugins/manifest-reference.md#fields)).

### AP-3-14 A connector has four fields

A connector MUST have the fields `type`, `url`, `title` and `description`, with some text in the last, and no other field.

- **Applies to:** every connector.
- **Reason:** the file goes to everyone who installs the plugin, so it holds no `headers`, `oauth` or other place for a secret. The services sign users in themselves.
- **Proof:** the fields are those four, and the description is not blank.
- **Review:** that the description says in one sentence what the service does.
- **Broken case:** `AFifthFieldIsFound`

```json
{
  "good": { "fields": ["type", "url", "title", "description"], "description": "Customer orders for SimpleApps staff." },
  "broken": { "fields": ["type", "url", "title", "description", "headers"], "description": "Customer orders for SimpleApps staff." }
}
```

Anthropic says not to put secrets in this file ([build your first plugin](https://claude.com/docs/plugins/quickstart.md#create-the-plugin)). Leaving out every other field is ours. As fields of a connector, `title` and `description` are on none of the pages read. Anthropic's own [claude-for-legal](https://github.com/anthropics/claude-for-legal/blob/main/ip-legal/.mcp.json) uses both, for every connector of its `ip-legal` plugin.

### AP-3-15 A connector is reached over HTTP

A connector's `type` MUST be `http`.

- **Applies to:** every connector.
- **Reason:** chat ignores a server that runs on the user's computer, and Claude Code takes a connector with no type for one.
- **Proof:** the text of the type.
- **Review:** Nothing.

```json
{
  "good": { "transport": "http" },
  "broken": { "transport": "sse" }
}
```

`transport` is the text in the field `type`. What chat ignores: [plugin feature support](https://claude.com/docs/plugins/platform-support). Claude Code reads a connector with no `type` as a local one and skips it ([HTTP servers](https://code.claude.com/docs/en/mcp.md#option-1-add-a-remote-http-server)), and calls `sse` deprecated ([SSE servers](https://code.claude.com/docs/en/mcp.md#option-2-add-a-remote-sse-server)). It still takes `sse` and `ws`; allowing only `http` is ours.

### AP-3-16 A connector is at an address we know

A connector's `url` MUST be a fixed address on a host of `augur-mcp.com` or on the host of a vendor the owner has agreed to.

- **Applies to:** every connector. The vendors agreed to are listed in `specs/vendor-hosts.json`.
- **Reason:** what a user asks goes to this address, so it is ours, or a vendor's that the owner has agreed to by name.
- **Proof:** the text starts with `https://`, then one label of small letters, digits and hyphens and `.augur-mcp.com/`, or a host on the list and `/`; and it holds no `${`.
- **Review:** that the owner agreed to each vendor on the list, on the day it gives.
- **Broken case:** `ALookalikeIsNotTheVendor`

```json
{
  "good": { "url": "https://api.augur-mcp.com/mcp", "hosts": [] },
  "broken": { "url": "https://mcp.vendor.example.lookalike.example/mcp", "hosts": ["mcp.vendor.example"] }
}
```

`hosts` are the hosts on the list. A vendor is added there with the day the owner agreed, and this spec stays as it is. Chat ignores a connector whose address holds `${user_config.*}` ([plugin feature support](https://claude.com/docs/plugins/platform-support)).

### AP-3-17 A connector has one name

A connector's `title` MUST be the name it is listed under.

- **Applies to:** every connector.
- **Reason:** a user can then say "use Augur Intelligence" and be understood on every surface.
- **Proof:** the title and the key under `mcpServers`, letter for letter.
- **Review:** that the service calls itself by the same name.

```json
{
  "good": { "key": "Augur API", "title": "Augur API" },
  "broken": { "key": "Augur API", "title": "Augur" }
}
```

### AP-3-18 The README of a connector says where data goes

The README of a plugin with a connector MUST give each connector's address and, under the heading `Privacy`, a link to SimpleApps' privacy policy.

- **Applies to:** every plugin that has an `.mcp.json`.
- **Reason:** on a Team or Enterprise plan an Owner adds the connector by hand and needs its address, and a user needs to know who handles what they ask.
- **Proof:** every connector's address is among the web addresses in the README, a heading is `Privacy`, and `https://www.simpleapps.com/privacy` is among the web addresses below it, up to the next heading.
- **Review:** that the README tells a Team or Enterprise user to ask an Owner, and, for a vendor's connector, that it says the data goes to the vendor and links the vendor's own policy.

```json
{
  "good": {
    "urls": ["https://api.augur-mcp.com/mcp"],
    "links": ["https://api.augur-mcp.com/mcp", "https://www.simpleapps.com/privacy"],
    "privacy": ["https://www.simpleapps.com/privacy"]
  },
  "broken": {
    "urls": ["https://api.augur-mcp.com/mcp"],
    "links": ["https://www.simpleapps.com/privacy"],
    "privacy": ["https://www.simpleapps.com/privacy"]
  }
}
```

`urls` are the addresses in `.mcp.json`, `links` every web address in the README, and `privacy` those under its `Privacy` heading. Who may add a connector: [custom connectors](https://support.claude.com/en/articles/11175166-get-started-with-custom-connectors-using-remote-mcp). On an Enterprise plan, that is also a person whose role lets them manage the organization's libraries.

### AP-3-19 A hooks file holds hooks

A plugin's `hooks/hooks.json` MUST have an object in `hooks` or a list in `modules`.

- **Applies to:** every plugin that has the file. One that is not a JSON object has neither.
- **Reason:** Claude Code does not load a file with neither, so the plugin arrives without its hooks.
- **Proof:** what kind of value each of the two fields holds.
- **Review:** Nothing.

```json
{
  "good": { "hooks": "absent", "modules": "list" },
  "broken": { "hooks": "absent", "modules": "absent" }
}
```

The kinds are `absent`, `object`, `list` and `other`. The two forms: [mods reference](https://code.claude.com/docs/en/plugins/mods/reference.md#files). Claude Code 2.1.358 was seen to report a file with neither, in `claude plugin validate` and as "Hook load failed" when the plugin loads.

### AP-3-20 A hook runs a file the plugin has

A file that a plugin's hooks name under `${CLAUDE_PLUGIN_ROOT}` MUST be in the plugin.

- **Applies to:** every plugin that has a `hooks/hooks.json`.
- **Reason:** a hook with a name typed wrong fails each time it runs, for everyone who installed the plugin, and on most events Claude Code goes on without it.
- **Proof:** each file named is among the plugin's files.
- **Review:** Nothing.
- **Broken case:** `AMissingFileIsFound`

```json
{
  "good": { "named": ["scripts/worktree.ts"], "files": ["README.md", "scripts/worktree.ts"] },
  "broken": { "named": ["scripts/worktrees.ts"], "files": ["README.md", "scripts/worktree.ts"] }
}
```

What a failed hook does: [block the action when a hook fails](https://code.claude.com/docs/en/hooks.md#block-the-action-when-a-hook-fails).

### AP-3-21 A language server is started by a program

A language server's `command` MUST name one program, without its arguments.

- **Applies to:** every server in a plugin's `.lsp.json`. A file that holds no server is taken as one with nothing in it.
- **Reason:** Claude Code skips the whole file when one server in it is wrong, and its own validator passes such a file.
- **Proof:** the command is not empty, and has no space unless it starts with `/`.
- **Review:** that the README says how to install the program.

```json
{
  "good": { "command": "example-server" },
  "broken": { "command": "example-server --stdio" }
}
```

The form: [lspServers](https://code.claude.com/docs/en/plugins/manifest-reference.md#lspservers). What the validator passes: [LSP servers](https://code.claude.com/docs/en/plugins/components.md#lsp-servers).

### AP-3-22 A language server names its file types

A language server MUST name at least one file extension, each starting with a dot.

- **Applies to:** the keys of `extensionToLanguage` for every server in a plugin's `.lsp.json`. A file that holds no server is taken as one with nothing in it.
- **Reason:** the same as for AP-3-21: Claude Code would skip the file.
- **Proof:** there is an extension, and the first character of each is a dot.
- **Review:** Nothing.

```json
{
  "good": { "extensions": [".php"] },
  "broken": { "extensions": ["php"] }
}
```

The form is on the pages AP-3-21 links.

### AP-3-23 A language server's file holds no license key

A plugin's `.lsp.json` MUST NOT have a field named `licenceKey` or `licenseKey`.

- **Applies to:** every field in the file, however deep.
- **Reason:** the file goes to everyone who installs the plugin.
- **Proof:** no field has either name.
- **Review:** any other secret, under any name.
- **Broken case:** `ALicenseKeyIsFound`

```json
{
  "good": { "keys": ["example-server", "command", "settings"] },
  "broken": { "keys": ["example-server", "command", "licenceKey"] }
}
```

### AP-3-24 A plugin has an icon

A plugin SHOULD have an icon at `.claude-plugin/icon.png`.

- **Applies to:** every plugin folder.
- **Reason:** Anthropic's directory reads it for the plugin's listing.
- **Proof:** the file is there.
- **Review:** that it is square, 512 to 2,048 pixels a side, and under 2 MB.

```json
{
  "good": { "files": ["icon.png", "plugin.json"] },
  "broken": { "files": ["plugin.json"] }
}
```

`files` are the names in the plugin's `.claude-plugin` folder. The path and the size are what `claude plugin validate --profile directory` asks for, seen with Claude Code 2.1.358. It takes the icon only once, the first time the plugin is saved or submitted. The [icon field](https://code.claude.com/docs/en/plugins/manifest-reference.md#directory-listing-fields) in `plugin.json` can name another file.

## What this spec does not cover

- What is inside a skill or a command.
- A mod's own code: see the wiki's Mods page.
- What `claude plugin validate --strict` already refuses, such as a field it does not know. This repo runs it too.
