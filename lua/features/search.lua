local function picker(key, name, desc, options)
	vim.keymap.set("n", "<leader>" .. key, function()
		local opts = options and options() or {}
		require("telescope.builtin")[name](opts)
	end, { desc = desc })
end

local function project()
	return { cwd = vim.fs.root(0, { ".git" }) or vim.fn.getcwd() }
end

picker("ff", "find_files", "Find files", function()
	-- The second pass lists symlinked and ignored paths, which the first one skips.
	return {
		find_command = {
			"sh",
			"-c",
			[[rg --files --hidden --glob '!.git' --glob '!/{.env,envs,_current_task,current_task.md}'
			rg --files --hidden --no-ignore --glob '!.git' .env envs _current_task current_task.md]],
		},
	}
end)
picker("fg", "live_grep", "Grep files")
picker("fG", "live_grep", "Grep in directory", function()
	local path = vim.fn.expand("%:p:h")
	if vim.bo.filetype == "NvimTree" then
		local node = require("nvim-tree.api").tree.get_node_under_cursor()
		path = node and (node.type == "directory" and node.absolute_path or vim.fs.dirname(node.absolute_path))
			or vim.fn.getcwd()
	end
	return { search_dirs = { path } }
end)
picker("fb", "buffers", "Buffers")
picker("fh", "help_tags", "Help tags")
picker("fT", "git_files", "Git files")
picker("gn", "git_status", "Git status")
picker("gc", "git_commits", "Git commits")
picker("gb", "git_branches", "Git branches")
picker("fr", "oldfiles", "Recent project files", project)
picker("fm", "find_files", "Modified Git files", function()
	local opts = project()
	opts.find_command = { "git", "-c", "core.quotePath=false", "diff", "--name-only", "--diff-filter=ACMRT", "HEAD" }
	return opts
end)
picker("ft", "grep_string", "Find TODO, FIXME and HACK", function()
	local opts = project()
	opts.search = [[\b(TODO|FIXME|HACK)\b]]
	opts.use_regex = true
	opts.additional_args = { "--glob", "!.godot/**", "--glob", "!node_modules/**", "--glob", "!build/**" }
	return opts
end)
picker("fs", "lsp_dynamic_workspace_symbols", "Workspace symbols")
picker("fR", "resume", "Resume last search")
