local function find_path_under_cursor()
	local name = vim.fn.expand("<cfile>")
	local path = vim.fn.fnamemodify(name, ":p")
	if vim.fn.filereadable(path) == 0 then
		path = vim.fn.systemlist({ "rg", "--files", "-g", "**/" .. name, "." })[1] or ""
	end
	if vim.fn.filereadable(path) == 1 then
		return path
	end
end

-- Agents print path:line. Opens it in a code window and keeps their split in view.
local function open_path_under_cursor(terminal)
	local path = find_path_under_cursor()
	if not path then
		return vim.notify("No file under cursor")
	end
	local name = vim.fn.expand("<cfile>")
	local line = vim.fn.expand("<cWORD>"):match(vim.pesc(name) .. ":(%d+)") or 1
	if terminal:is_floating() then
		terminal:hide()
	end
	for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
		if vim.bo[vim.api.nvim_win_get_buf(win)].buftype == "" then
			vim.api.nvim_set_current_win(win)
			break
		end
	end
	vim.cmd(("drop +%s %s"):format(line, vim.fn.fnameescape(path)))
end

local function preview_image_under_cursor()
	local path = find_path_under_cursor()
	if not path or not Snacks.image.supports_file(path) then
		return vim.notify("No image under cursor")
	end
	if not Snacks.image.supports_terminal() then
		return vim.ui.open(path)
	end
	local win = Snacks.win({
		width = 0.8,
		height = 0.8,
		border = "rounded",
		title = vim.fs.basename(path),
		keys = { ["<Esc>"] = "close" },
	})
	-- A new buffer each time: an image buffer shown again stays blank.
	-- Snacks caches by path; clear it so an overwritten PNG shows its new content.
	Snacks.image.image.clear()
	Snacks.image.buf.attach(win.buf, { src = path })
end

return {
	{ "ellisonleao/gruvbox.nvim", priority = 1000 },
	{ "nvim-tree/nvim-web-devicons" },
	{
		"nvim-tree/nvim-tree.lua",
		version = "*",
		dependencies = { "nvim-tree/nvim-web-devicons" },
		config = function()
			local function on_attach(bufnr)
				local api = require("nvim-tree.api")
				local function opts(desc)
					return { desc = "nvim-tree: " .. desc, buffer = bufnr, noremap = true, silent = true, nowait = true }
				end
				-- load all default keymaps
				api.map.on_attach.default(bufnr)
				-- drop nvim-tree's <C-t> so the global terminal <C-t> works in the tree
				pcall(vim.keymap.del, "n", "<C-t>", { buffer = bufnr })
				-- remap nvim-tree's "open in new tab" to <C-o>
				vim.keymap.set("n", "<C-o>", api.node.open.tab, opts("Open: In New Tab"))
			end
			local function tree_width()
				return math.max(20, math.min(45, math.floor(vim.o.columns * 0.23)))
			end

			require("nvim-tree").setup({
				on_attach = on_attach,
				view = { width = tree_width },
				hijack_netrw = false,
				disable_netrw = true,
				renderer = { group_empty = true },
				filters = { dotfiles = false },
				git = { enable = true },
				filesystem_watchers = {
					-- Keep the default exclusions and avoid a redraw per Git object directory.
					ignore_dirs = {
						"/.ccls-cache",
						"/build",
						"/node_modules",
						"/target",
						"/.zig-cache",
						[[/\.git/objects\(/\|$\)]],
						[[/\.godot\(/\|$\)]],
						[[/dist\(/\|$\)]],
						[[/generated\(/\|$\)]],
						[[/\.venv\(/\|$\)]],
					},
				},
				actions = { open_file = { quit_on_open = false } },
			})
			vim.api.nvim_create_autocmd("VimResized", {
				callback = function()
					local win = require("nvim-tree.api").tree.winid()
					if win then
						vim.api.nvim_win_resize(win, tree_width(), -1, {})
					end
				end,
			})
		end,
	},
	{
		"nvim-lualine/lualine.nvim",
		dependencies = { "nvim-tree/nvim-web-devicons" },
		config = function()
			require("lualine").setup({
				options = {
					icons_enabled = false,
					theme = "auto",
					component_separators = { left = "", right = "" },
					section_separators = { left = "", right = "" },
					disabled_filetypes = {
						"alpha",
						"dashboard",
						"NvimTree",
						"Outline",
						"packer",
						"diff",
					},
					always_divide_middle = true,
				},
				sections = {
					lualine_a = { "mode" },
					lualine_b = {
						function()
							return vim.b.gitsigns_head or ""
						end,
						{
							"diff",
							source = function()
								local s = vim.b.gitsigns_status_dict
								if s then
									return { added = s.added, modified = s.changed, removed = s.removed }
								end
							end,
						},
						"diagnostics",
					},
					lualine_c = { "filename" },
					lualine_x = { "encoding", "fileformat", "filesize" },
					lualine_y = { "progress" },
					lualine_z = {
						function()
							return vim.g.claude_activity and "Claude: " .. vim.g.claude_activity or ""
						end,
						function()
							return vim.g.opencode_activity and "OC: " .. vim.g.opencode_activity or ""
						end,
						{
							function()
								local ok, opencode = pcall(require, "opencode")
								return ok and opencode.statusline() or ""
							end,
						},
						"location",
					},
				},
				inactive_sections = {
					lualine_a = { "filename" },
					lualine_b = {},
					lualine_c = {},
					lualine_x = { "location" },
					lualine_y = {},
					lualine_z = {},
				},
				tabline = {},
				extensions = {},
			})
		end,
	},
	{
		"folke/snacks.nvim",
		priority = 1000,
		lazy = false,
		config = function()
			require("snacks").setup({
				input = { enabled = true },
				terminal = { enabled = true },
				bigfile = {
					enabled = true,
					setup = function(ctx)
						vim.diagnostic.enable(false, { bufnr = ctx.buf })
						vim.b[ctx.buf].completion = false
						vim.b[ctx.buf].snacks_indent = false
						vim.bo[ctx.buf].syntax = ""
					end,
				},
				indent = { enabled = true, animate = { enabled = false } },
				zen = { enabled = true },
				words = { enabled = true },
				image = { enabled = true },
				styles = { terminal = { keys = { gf = open_path_under_cursor, K = preview_image_under_cursor } } },
			})
		end,
	},
	{
		"folke/which-key.nvim",
		event = "VeryLazy",
		config = function()
			require("which-key").setup({
				win = { border = "rounded" },
				spec = {
					{ "<leader>f", group = "Find" },
					{ "<leader>g", group = "Git" },
					{ "<leader>h", group = "Hunks" },
					{ "<leader>d", group = "Debug" },
					{ "<leader>j", group = "Code jumps" },
					{ "<leader>G", group = "Godot" },
					{ "<leader>A", group = "Agent review" },
					{ "<leader>t", group = "Tree, toggles and tests" },
				},
			})
		end,
	},
}
