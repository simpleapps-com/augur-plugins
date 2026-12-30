# augur-blood-lsp

**Claude Code only.** For developers writing [Blood](https://blood-lang.org) (`.blood` files) in a SimpleApps project folder. claude.ai chat and Cowork ignore LSP servers, so this plugin does nothing there.

It runs Blood's own language server, `blood lsp`, so Claude gets:

- **Errors after each edit**, without running `blood check`.
- **Hover, go to definition and symbol search**, in one file or across the workspace.

**Find references is not supported.** Blood's server [does not have it yet](https://github.com/anomalyco/blood/blob/HEAD/editors/README.md), so finding callers still takes a text search.

## Start Claude Code from the project folder

The plugin expects the SimpleApps layout, with the code repo in `repo/`:

```
my-project/          start Claude Code here
  repo/              the code repo
    workspace.blood  names the folders that hold Blood packages
    my-package/
      package.blood
      src/
```

Blood's server looks for `workspace.blood` or `package.blood` in the folder it is given, and this plugin gives it `repo/`.

- **Blood beside TypeScript:** keep each Blood package in its own folder and name it in `workspace.blood`, as above. With `package.blood` at the top of a repo that has pnpm's `node_modules`, the server stopped at the first symlink there and answered nothing (seen with Blood 0.0.27).
- **Started inside the code repo itself:** not supported. The plugin then points at a `repo/` folder that does not exist, so do not expect Blood errors or lookups. Start Claude Code one folder up.
- **Blood code outside `repo/`**, such as a git worktree in `worktrees/`, is outside the folder the server is given.

## Install

1. Install Blood, once per machine. Its [README](https://github.com/anomalyco/blood#readme) lists the systems it supports.
   ```
   curl -fsSL https://blood-lang.org/install.sh | sh
   ```
2. Put `~/.blood/bin` on your PATH, in your shell's startup file (`~/.zshrc` for zsh), then open a new terminal:
   ```
   export PATH="$HOME/.blood/bin:$PATH"
   ```
   `blood --version` should now print a version.
3. Install the plugin:
   ```
   /plugin install augur-blood-lsp --marketplace simpleapps-com/augur-plugins
   ```
4. Run `/reload-plugins`, or start a new session.

## Check it works

Tested on macOS with Blood 0.0.27 and Claude Code 2.1.358.

In a project with Blood, started from the project folder, ask Claude to:

1. Put a type error in a `.blood` file. The error should be reported right after the edit. Then have Claude undo it.
2. Use the LSP tool on a function used in that file: hover, go to definition, and a search of the workspace for its name.

If nothing comes back, open `/plugin` and look at the Errors tab. `Executable not found in $PATH: "blood"` means step 2 of the install is missing in the terminal that Claude Code was started from.

A project with no Blood needs no change: Claude Code [starts a language server](https://code.claude.com/docs/en/plugins/code-intelligence.md) the first time Claude edits a file of its type.

## Privacy

The language server runs on your computer and reads your project's files. The plugin itself sends nothing anywhere. See https://www.simpleapps.com/privacy.
