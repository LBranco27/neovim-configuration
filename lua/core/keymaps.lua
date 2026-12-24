vim.keymap.set({ "n", "x" }, "<leader>y", '"+y', { desc = "Yank to clipboard" })
vim.keymap.set({ "n", "x" }, "<leader>p", '"+p', { desc = "Paste from clipboard" })
vim.keymap.set({ "n", "x" }, "<leader>P", '"+P', { desc = "Paste before from clipboard" })
vim.keymap.set("n", "<leader>t", function()
	require("nvim-tree.api").tree.toggle({ find_file = true })
end, { desc = "Toggle file tree" })

local virtual_text
vim.keymap.set("n", "<leader>td", function()
	local current = vim.diagnostic.config().virtual_text
	if current then
		virtual_text = current
	end
	vim.diagnostic.config({ virtual_text = not current and (virtual_text or true) })
end, { desc = "Toggle inline diagnostics" })
vim.keymap.set("n", "<leader>ti", function()
	local filter = { bufnr = 0 }
	vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled(filter), filter)
end, { desc = "Toggle buffer inlay hints" })
vim.keymap.set("n", "<leader>tz", function()
	Snacks.zen()
end, { desc = "Toggle distraction-free mode" })
vim.keymap.set("n", "<leader>fd", function()
	vim.diagnostic.setqflist({ open = true })
end, { desc = "Workspace diagnostics" })
vim.keymap.set("n", "<leader>e", vim.diagnostic.open_float, { desc = "Line diagnostics" })
vim.keymap.set("n", "<leader>ww", function()
	vim.wo.wrap = not vim.wo.wrap
end, { desc = "Toggle word wrap" })
vim.keymap.set("n", "<leader>gg", ":tab Git<CR>", { noremap = true, silent = true, desc = "Fugitive" })
vim.keymap.set("n", "<leader>u", function()
	vim.cmd.packadd("nvim.undotree")
	vim.cmd.Undotree()
end, { desc = "Undotree" })
-- Ctrl-l, the built-in key for this, selects Harpoon 4.
vim.keymap.set("n", "<Esc>", function()
	vim.api.nvim_buf_clear_namespace(0, vim.api.nvim_create_namespace("nvim.multicursor"), 0, -1)
end, { desc = "Clear extra cursors" })
vim.keymap.set("n", "]r", function()
	Snacks.words.jump(vim.v.count1, true)
end, { desc = "Next use of the symbol" })
vim.keymap.set("n", "[r", function()
	Snacks.words.jump(-vim.v.count1, true)
end, { desc = "Previous use of the symbol" })
vim.keymap.set("t", "<Esc>", "<C-\\><C-n>", { desc = "Leave terminal mode" })
vim.keymap.set("t", "<C-[>", "<C-\\><C-n>", { desc = "Leave terminal mode" })
vim.keymap.set({ "n", "t" }, "<C-t>", function()
	-- Without the double-Esc map, a single Esc leaves terminal mode.
	Snacks.terminal.toggle(nil, { win = { position = "float", keys = { term_normal = false } } })
end, { desc = "Floating terminal" })

require("features.search")
require("features.review").setup()
require("languages.godot").setup()
