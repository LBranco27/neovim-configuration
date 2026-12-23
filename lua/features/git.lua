-- Gitsigns
local gitsigns = require("gitsigns")
do
	gitsigns.setup({
		signs = {
			add = { text = "┃" },
			change = { text = "┃" },
			delete = { text = "_" },
			topdelete = { text = "‾" },
			changedelete = { text = "~" },
			untracked = { text = "┆" },
		},
		signs_staged = {
			add = { text = "┃" },
			change = { text = "┃" },
			delete = { text = "_" },
			topdelete = { text = "‾" },
			changedelete = { text = "~" },
			untracked = { text = "┆" },
		},
		signs_staged_enable = true,
		signcolumn = true,
		numhl = false,
		linehl = false,
		word_diff = false,
		watch_gitdir = { follow_files = true },
		auto_attach = true,
		attach_to_untracked = false,
		current_line_blame = false,
		current_line_blame_opts = {
			virt_text = true,
			virt_text_pos = "eol",
			delay = 1000,
			ignore_whitespace = false,
			virt_text_priority = 100,
			use_focus = true,
		},
		current_line_blame_formatter = "<author>, <author_time:%R> - <summary>",
		sign_priority = 6,
		update_debounce = 100,
		max_file_length = 40000,
		preview_config = {
			style = "minimal",
			relative = "cursor",
			row = 0,
			col = 1,
		},
		on_attach = function(bufnr)
			if vim.bo[bufnr].filetype == "bigfile" then
				return false
			end
			local function map(mode, l, r, opts)
				opts = opts or {}
				opts.buffer = bufnr
				vim.keymap.set(mode, l, r, opts)
			end

			map("n", "]c", function()
				if vim.wo.diff then
					vim.cmd.normal({ "]c", bang = true })
				else
					gitsigns.nav_hunk("next")
				end
				vim.cmd.normal({ "zz", bang = true })
			end, { desc = "Next hunk" })

			map("n", "[c", function()
				if vim.wo.diff then
					vim.cmd.normal({ "[c", bang = true })
				else
					gitsigns.nav_hunk("prev")
				end
				vim.cmd.normal({ "zz", bang = true })
			end, { desc = "Previous hunk" })

			map("n", "<leader>hs", gitsigns.stage_hunk, { desc = "Stage hunk" })
			map("n", "<leader>hr", gitsigns.reset_hunk, { desc = "Reset hunk" })

			map("v", "<leader>hs", function()
				gitsigns.stage_hunk({ vim.fn.line("."), vim.fn.line("v") })
			end, { desc = "Stage selection" })
			map("v", "<leader>hr", function()
				gitsigns.reset_hunk({ vim.fn.line("."), vim.fn.line("v") })
			end, { desc = "Reset selection" })

			map("n", "<leader>hS", gitsigns.stage_buffer, { desc = "Stage buffer" })
			map("n", "<leader>hR", gitsigns.reset_buffer, { desc = "Reset buffer" })
			map("n", "<leader>hp", gitsigns.preview_hunk, { desc = "Preview hunk" })
			map("n", "<leader>hi", gitsigns.preview_hunk_inline, { desc = "Preview hunk inline" })
			map("n", "<leader>hb", function()
				gitsigns.blame_line({ full = true })
			end, { desc = "Blame line" })
			map("n", "<leader>hd", gitsigns.diffthis, { desc = "Diff against index" })
			map("n", "<leader>hD", function()
				gitsigns.diffthis("~")
			end, { desc = "Diff against last commit" })
			map("n", "<leader>hQ", function()
				gitsigns.setqflist("all")
			end, { desc = "All hunks to quickfix" })
			map("n", "<leader>hq", gitsigns.setqflist, { desc = "Buffer hunks to quickfix" })
			map("n", "<leader>tb", gitsigns.toggle_current_line_blame, { desc = "Toggle line blame" })
			map("n", "<leader>tw", gitsigns.toggle_word_diff, { desc = "Toggle word diff" })
			map({ "o", "x" }, "ih", gitsigns.select_hunk, { desc = "Select hunk" })
		end,
	})

	-- Gitsigns does not attach to untracked files, so they get no buffer-local <leader>hs.
	-- This fallback marks them intent-to-add; gitsigns then attaches and the file shows as
	-- one hunk, staged hunk by hunk from there.
	vim.keymap.set("n", "<leader>hs", function()
		local buf = vim.api.nvim_get_current_buf()
		local file = vim.api.nvim_buf_get_name(buf)
		if file == "" or vim.bo[buf].buftype ~= "" then
			return
		end
		local cmd = { "git", "-C", vim.fs.dirname(file), "add", "-N", "--", file }
		vim.system(
			cmd,
			{},
			vim.schedule_wrap(function(result)
				if result.code ~= 0 then
					return vim.notify("git add -N failed: " .. vim.trim(result.stderr), vim.log.levels.ERROR)
				end
				if vim.api.nvim_buf_is_loaded(buf) and vim.api.nvim_buf_get_name(buf) == file then
					vim.api.nvim_buf_call(buf, function()
						gitsigns.attach()
					end)
				end
				vim.notify("Intent-to-add: " .. vim.fn.fnamemodify(file, ":."))
			end)
		)
	end, { desc = "Intent-to-add untracked file" })
end

-- Global ]c / [c always center screen (buffer-local gitsigns ones override these)
vim.keymap.set("n", "]c", function()
	vim.cmd.normal({ "]c", bang = true })
	vim.cmd.normal({ "zz", bang = true })
end, { desc = "Next diff/hunk and center" })

vim.keymap.set("n", "[c", function()
	vim.cmd.normal({ "[c", bang = true })
	vim.cmd.normal({ "zz", bang = true })
end, { desc = "Prev diff/hunk and center" })

-- Restore only diagnostics suppressed by this hook.
vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost" }, {
	callback = function(args)
		local buf = args.buf
		if vim.bo[buf].buftype ~= "" or vim.bo[buf].filetype == "bigfile" then
			return
		end
		local conflict = vim.api.nvim_buf_call(buf, function()
			return vim.fn.search("^<<<<<<<", "ncw") > 0
		end)
		local filter = { bufnr = buf }
		if conflict and vim.diagnostic.is_enabled(filter) then
			vim.b[buf].conflict_suppressed = true
			vim.diagnostic.enable(false, filter)
		elseif not conflict and vim.b[buf].conflict_suppressed then
			vim.b[buf].conflict_suppressed = nil
			vim.diagnostic.enable(true, filter)
		end
	end,
})

-- Track named branches per client and worktree. A commit leaves the branch unchanged.
local client_branches = setmetatable({}, { __mode = "k" })
vim.api.nvim_create_autocmd({ "LspAttach", "FocusGained", "BufEnter" }, {
	callback = function(args)
		local clients = vim.lsp.get_clients({ bufnr = args.buf })
		if #clients == 0 then
			return
		end
		local dir = vim.fn.FugitiveGitDir(args.buf)
		if dir == "" then
			return
		end
		local branch = vim.fn.FugitiveHead(0, dir)
		if branch == "" then
			return
		end

		local restart = false
		for _, client in ipairs(clients) do
			local branches = client_branches[client] or {}
			client_branches[client] = branches
			if not branches[dir] then
				branches[dir] = branch
			elseif branches[dir] ~= branch and args.event ~= "LspAttach" then
				branches[dir] = branch
				restart = true
			end
		end
		if restart then
			vim.cmd("lsp restart")
		end
	end,
})
