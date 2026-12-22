# Review

**Task ID**: ad-hoc\
**Verdict**: Approve with comments\
**Scope**: All 25 tracked Neovim configuration files, including plugin pins and the two pending Git freeze fixes.\
**Revision**: `ace29303840377f00203848298fcf9c47ed292c1` plus unstaged edits to `lua/branco/git.lua` and `lua/plugins/specs/ui.lua`. No staged changes.

## Findings

The locations below refer to the reviewed revision. The status on each finding
describes the subsequent changes in this working tree.

- **[P2] Fixed — Full tree reloads still block navigation**\
  `lua/branco/git.lua:190-198`, `lua/plugins/specs/ui.lua:26` — Every `BufEnter`, `FocusGained` and `TermLeave` reloads the explorer. The installed NvimTree runs Git status synchronously for each known project on that path, with a 4,000 ms timeout per job. One expanded-tree refresh took 204 ms in isolation.\
  Fix: Keep `checktime` for external edits and rely on the existing tree watchers. Reserve full reloads for explicit refreshes or a demonstrated missed event.

- **[P2] Fixed — Tree-sitter installation and text objects are inactive**\
  `lua/branco/treesitter.lua:6-45` — The installed `main` branch ignores the old `ensure_installed`, `highlight` and `textobjects` options. Only the separate `FileType` callback starts highlighting. The declared function and class mappings never register.\
  Fix: Provision parsers explicitly, configure `nvim-treesitter-textobjects` separately and bind its select/move functions. Keep `]c` and `[c` for Git hunks. Use the `sh` filetype for shell scripts.

- **[P2] Fixed — Seven installed plugins lag behind the lockfile**\
  `lazy-lock.json:13,28-29,33,35,37,52` — Local Git history shows `gitsigns.nvim`, `nvim-lint`, `nvim-lspconfig`, `nvim-treesitter`, `nvim-web-devicons`, `opencode.nvim` and `vimtex` are 1–18 commits behind their pins. A fresh installation can behave differently.\
  Fix: Check those plugin worktrees for local edits and restore the pinned revisions with `:Lazy restore`. Review newer upstream releases separately.

- **[P2] Fixed — Debugger virtual text fails silently**\
  `lua/branco/dap.lua:6-8` — The plugin exports `nvim-dap-virtual-text`; the shorter module name fails inside an unchecked `pcall`.\
  Fix: Require `nvim-dap-virtual-text` and surface setup errors for installed plugins.

- **[P2] Fixed — Java setup never runs**\
  `lua/branco/java.lua:1-6`, `lua/plugins/specs/lsp.lua:8` — Nothing loads `branco.java`, so the installed JDT LS launcher never runs through this configuration. Root discovery also starts at the working directory.\
  Fix: Run the setup for each Java buffer via `ftplugin/java.lua`, resolving the project root from that file.

- **[P2] Fixed — Conflict detection overwrites diagnostic preferences**\
  `lua/branco/git.lua:133-157` — Every conflict-free save enables diagnostics, even if manually disabled. Saving newly introduced conflict markers does not disable them. The check copies the whole buffer on reads and writes.\
  Fix: Track whether this hook suppressed diagnostics, restore only that state, and check both transitions using a buffer search that preserves the cursor.

- **[P2] Fixed — Filetype settings can arrive after initialization**\
  `lua/plugins/specs/lang.lua:3-4`, `after/ftplugin/tex.lua:1`, `after/ftplugin/cs.lua:1-16` — Loading VimTeX only for `tex` leaves inverse search unavailable before a TeX buffer opens. The viewer and OmniSharp runtime settings can be applied after their plugins initialize.\
  Fix: Load VimTeX at startup and put the global settings in each plugin's `init` function.

- **[P3] Fixed — Update command reports success too early**\
  `lua/branco/init.lua:21-30`, `best_commands.txt:1-4` — `:UpdateAll` announces completion even after a caught error or while jobs are running. `:MasonUpdate` refreshes registries only. The command notes reference three unused plugin managers.\
  Fix: Report dispatch and completion separately, preserve failures, and document the actual Lazy, Mason and parser workflows.

- **[P3] Duplicate fixed; shared prefix retained by request — Keymaps collide or wait for another key**\
  `lua/branco/keymaps.lua:4-6,14-15`, `lua/branco/dap.lua:49`, `lua/branco/git.lua:98-99` — DAP overwrites diagnostics on `<leader>do`. The tree toggle `<leader>t` is a prefix of `<leader>tb` and `<leader>tw` in Git buffers.\
  Resolution: `<leader>e` opens diagnostics and `<leader>do` steps over. The user requested preserving `<leader>t`, `<leader>tb` and `<leader>tw`, so the prefix timeout remains.

- **[P3] Fixed — Python tools load at startup; lint setup is empty**\
  `lua/branco/init.lua:32-36,53-71`, `lua/branco/dap.lua:25-27`, `lua/plugins/specs/lsp.lua:4,9-11` — Startup calls `require` for the Python debugger and test adapter despite their filetype triggers. `nvim-lint` has no configured linter or trigger.\
  Fix: Move Python setup to the corresponding plugin configuration or first use. Remove the empty block and keep `nvim-lint` only if it covers a gap in LSP diagnostics.

- **[P3] Fixed — TypeScript support depends on project-local tooling**\
  `lua/branco/lsp.lua:80-83,98` — `ts_ls` is enabled, but `typescript-language-server` was absent from the inspected PATH and Mason bin directory. Projects without a local executable can fail to start it.\
  Fix: Document the project dependency or provision a shared executable if TypeScript support is needed across projects.

- **[P3] Fixed — Directory grep assumes a tree node exists**\
  `lua/branco/telescope.lua:8-14` — `get_node_under_cursor()` can return `nil` on a non-node line, making `<leader>fG` fail at `node.type`.\
  Fix: Check for a node before reading its fields and use the tree root or return with a short message.

## Original validation

Reviewed tracked files against Neovim 0.13.0 and installed plugin sources; compared all 52 checkouts with the lockfile locally. No upstream version scan or upgrades. `git diff --check` passed. A headless watcher check excluded 174 object subdirectories and observed one index redraw. NvimTree's silent netrw cleanup set `E216` under `-u NONE`. The environment blocked the separate LSP branch-change test; that path was reviewed statically. No live session or repository history was changed.

## Follow-up checks

- The startup inventory retained 154 global mappings and descriptions excluding internal `<Plug>` entries and the requested `Space ft` change. Git buffer mappings were checked after attachment. Headless startup loaded 24 plugins, down from 45.
- All 52 checkouts matched the lockfile. All 16 parsers and highlight queries loaded. A function motion and visual selection worked.
- With the configured tree, 75 object subdirectories had no watcher. One simulated index event drew once and 27 focus events added no draws. The Lua client stayed attached on repeated focus; actual branch switching remains untested.
- Python and TypeScript clients attached. Java started on existing files and after first save on new files. DAP, its UI, virtual text and Neotest loaded on demand. VimTeX inverse search and the OmniSharp settings were available at startup.
- Conflict transitions preserved manual diagnostic suppression. A tree line without a node opened directory grep. Session restoration, snapshots, scene switching, GDScript formatting/linting and large-file handling passed isolated checks.
- The Godot launch, reconnect and agent checks used test doubles. No real agent submission, debugger session or plugin update was run. `:UpdateAll` was inspected statically.
