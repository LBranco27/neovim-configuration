-- Terminal edits do not always produce FocusGained. NvimTree handles its own changes.
vim.api.nvim_create_autocmd({ "TermLeave", "BufEnter", "FocusGained" }, {
	callback = function(args)
		if args.event == "BufEnter" then
			if vim.bo[args.buf].buftype == "" then
				vim.cmd("silent! checktime " .. args.buf)
			end
		else
			vim.cmd("silent! checktime")
		end
	end,
})

vim.api.nvim_create_autocmd({ "BufWinEnter", "WinEnter" }, {
	callback = function()
		if vim.w.task_highlight then
			pcall(vim.fn.matchdelete, vim.w.task_highlight)
			vim.w.task_highlight = nil
		end
		if vim.bo.buftype == "" and vim.bo.filetype ~= "bigfile" then
			vim.w.task_highlight = vim.fn.matchadd("Todo", [[\C\<\%(TODO\|FIXME\|HACK\)\>]])
		end
	end,
})

vim.api.nvim_create_user_command("UpdateAll", function()
	-- These commands own their jobs and report their results independently.
	for _, command in ipairs({ "Lazy update", "MasonUpdate", "TSUpdate" }) do
		local ok, err = pcall(vim.cmd, command)
		if not ok then
			vim.notify(command .. ": " .. tostring(err), vim.log.levels.ERROR)
			return
		end
	end
	vim.notify("Started plugin, Mason registry and parser updates. Check each job for results.")
end, { desc = "Start plugin, registry and parser updates" })
