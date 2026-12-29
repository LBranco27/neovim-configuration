# Neovim

Start `nvim` in a Git worktree to resume its files. Use `nvim path/to/file` to
open a file directly and leave the saved session alone; the tree then stays closed,
so `:wq` exits. The leader is `Space`. Press it and pause to see WhichKey.

## Find and navigate

| Keys | Action |
| --- | --- |
| `Space ft` | Search the project for `TODO`, `FIXME` and `HACK` |
| `Space fT` | Find Git files (previously `Space ft`) |
| `Space fr` / `Space fm` | Recent project files / tracked files changed against `HEAD` |
| `Space fs` / `Space fR` | Workspace symbols / resume the last Telescope picker |
| `Space ff` / `Space fg` / `Space fG` | Find files / live grep / grep the current directory or selected tree node |
| `Space e` / `Space fd` | Show line diagnostics / list workspace diagnostics |
| `Space td` / `Space ti` / `Space tz` | Toggle inline diagnostic text / buffer inlay hints / zen mode |
| `Space cd` | Write a docstring for the function under the cursor |
| `Space gw` | Choose a Git worktree and open its file picker in a new tab |
| `Space gh` | Send hunks to quickfix; use `]q` and `[q` across files |
| `]c` / `[c` | Next / previous hunk in this file |
| `]r` / `[r` | Next / previous use of the symbol under the cursor |
| `gf` in a terminal | Open the `path:line` under the cursor in a code window |
| `K` in a terminal | Preview the image path under the cursor; `q` or `Esc` closes it. Outside kitty it opens the default app |
| `gx` | Open the path under the cursor in the default app; select a path that wraps first |

`Space ff` includes dotfiles, plus `.env`, `envs/`, `_current_task/` and
`current_task.md` when they are ignored or symlinked.

To edit every match of a word at once, press `zq*` on it, then `gvc` and type.
For part of the file, press `*`, select the lines, then `zqgn` and `gvc`. `Esc`
clears the extra cursors; one `u` undoes the edit.

In kitty, images open in the editor and show inside Markdown. PNG works as is;
other formats need ImageMagick.

Claude and OpenCode also show images in their terminals in kitty.
`lua/features/agent_images.lua` passes them on. Claude needs fullscreen mode
(`/tui fullscreen`) and runs through `scripts/claude_images.py`, which identifies the terminal
as kitty. OpenCode needs `"image_preview": true` and `"verbosity": "medium"` under `session` in
its `cli.json`; it shows the images attached or read by a tool. If an update breaks their
display, set `agent_images = false` in `lua/plugins/agents.lua`.

In languages with Tree-sitter queries, select a function with `vaf` or its
body with `vif`. Use `vac` and `vic` for classes. `Space jnf` and `Space jpf`
jump to the next and previous function start. Replace `f` with `c` for classes,
or use uppercase `F` and `C` for ends.

`Space do` steps over in DAP. `Space tn`, `Space tf` and `Space ts` run the
nearest Python test, run file tests and toggle the test summary. `Space t`
still toggles the tree after the mapping timeout because it shares a prefix
with these keys and the Git toggles `Space tb` and `Space tw`.

## Review edits

1. Save any edits you want in the baseline. Press `Space As` and wait for
   “Snapshot ready”. This replaces the in-memory snapshot for this worktree.
2. Open Claude with `F11` or OpenCode with `F12`. `Ctrl-a` keeps the existing
   agent routing. `Space Ac` drafts the selection or current line plus overlapping
   diagnostics in the visible agent terminal. If both are visible, the last
   toggled agent wins. Check the draft before submitting it.
3. Press `Space Ar` to see disk changes since the snapshot in a read-only
   diff tab. `Space Ad` compares the working tree to `HEAD`, including
   non-ignored untracked files. Close the review with `:tabclose`.

Snapshots include prior dirty files, so you can see subsequent changes to the
same lines. They capture changes by **time**, including edits from other tools
or people. Unsaved text and staging-only differences are outside the comparison.
The snapshot is lost on exit. It creates no stash, commit or index entry.
Local copies are limited to 500 paths, 1 MiB per text file and 12 MiB total.
The review flags skipped files and limits large diffs. For OpenCode status,
connect the plugin through `Ctrl-x` (the OpenCode picker). `F12` alone toggles
the terminal. Claude status depends on terminal progress reports.

## Godot

Open a file under `project.godot`. Run the Godot editor for the same project
to provide GDScript LSP on localhost (`GDScript_Port`, default `6005`).
Neovim retries while scripts are waiting. The Godot debugger uses port `6006`.

| Keys | Action |
| --- | --- |
| `Space Ga` | Follow explicit `res://` script references between `.tscn` and `.gd` files |
| `Space Gp` / `Space Gr` | Run the saved project / current `.tscn` with `godot` |
| `Space Gs` / `Space Gg` / `Space Gf` | Find scenes / scripts / resources and shaders |
| `Space Gd` | Open stable Godot docs for the class name under the cursor |

Run one instance at a time. On exit, messages with `res://file:line` locations
open in quickfix. Use `:cclose` to dismiss. Saving GDScript runs `gdlint` and
formats asynchronously with `gdformat`. Scene files are excluded from automatic
formatting. Lua uses StyLua; Python uses Ruff, which also sorts imports. Other buffers
can use LSP formatting, except JSON. `:Prettier` formats the current buffer on demand.

## Sessions and maintenance

Interactive launches without file arguments save and restore project files,
tabs, split layout and cursors. Only readable, listed files under the launch
worktree are included. Terminals and unsaved contents are excluded. Sessions
are local JSON files under `stdpath('state')`, named `project-<hash>.json`.
Use `:ProjectSave` and `:ProjectRestore` manually in the launch worktree.
For recovery, launch with a file argument, arrange the files and run `:ProjectSave`.

This configuration targets Neovim 0.13 on Linux. Keep `git`, `rg`, a C compiler
and the Tree-sitter CLI available. Use `:InstallParsers` after setup. Use
`:Mason` to manage `lua-language-server`, `json-lsp`, `ty`, `pyright`, `ruff`, `debugpy`,
`stylua`, `prettier`, `gdtoolkit`, `rust-analyzer` and `typescript-language-server`.
Mason installs Python tools from PyPI, not the global pip index. Tools on `PATH`, such
as a project's own `ruff`, win over Mason's. Python debugging uses Mason's `debugpy`,
so project environments do not need it.

The nearest `.venv` in or above the current directory goes first on `PATH`, so terminals,
agents and tools use it. Without one, or with an environment already active, `PATH` stays
as it was. `ty` checks types with the nearest `.venv` above a file. To go back to Pyright,
replace `"ty"` with `"pyright"` in the last line of `setup` in `lua/languages/python.lua`.

Use `:Lazy profile` to inspect startup and `:ConformInfo` to check formatters.
NvimTree ignores Git object and generated directories; `:NvimTreeRefresh`
forces a refresh. Large files skip highlighting, completion and diagnostics.

NvimTree uses 23% of the editor width, clamped to 20-45 columns. To keep a
fixed width after opening, remove its `VimResized` block in `lua/plugins/ui.lua`.
If an older session gets stuck after a `configure_width` error, run `:NvimTreeClose`,
resize the terminal and restore its size, then run `:NvimTreeOpen`.

Commits on the same branch leave LSP clients running. On a named branch
change the current buffer's clients restart when the buffer or editor regains focus.

`:UpdateAll` starts plugin, registry and parser updates. Check each job for errors.
`opencode.nvim` is pinned in `lua/plugins/agents.lua` and stays put. Mason's registry
refresh leaves installed tools at their existing versions. To roll back plugin changes,
restore the desired `lazy-lock.json` from version control, then run `:Lazy restore` and
restart. For configuration recovery, use `nvim --clean` and restore `init.vim` and
`lua/` from the same revision after saving local edits.

`init.vim` loads `lua/core/`. Plugin specifications live in `lua/plugins/`,
editor workflows in `lua/features/`, and language setup in `lua/languages/`.
See [best_commands.txt](best_commands.txt) for command reminders.
