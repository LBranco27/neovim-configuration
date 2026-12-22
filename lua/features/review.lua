local M = {}
local snapshots = {}
local max_file, max_total = 1024 * 1024, 12 * 1024 * 1024
local missing = vim.NIL

local function root()
	return vim.fs.root(0, ".git") or vim.fs.root(vim.fn.getcwd(), ".git")
end

local function git(dir, args, done)
	local cmd = vim.list_extend({ "git", "--no-pager", "-C", dir }, args)
	local chunks, size, read_error = {}, 0, nil
	-- Drain the process without retaining an unbounded diff or a partial filename.
	local function collect(err, data)
		if err then
			read_error = err
			return
		end
		if data and size <= max_total then
			size = size + #data
			table.insert(chunks, data)
		end
	end
	vim.system(
		cmd,
		{ stdout = collect },
		vim.schedule_wrap(function(result)
			if result.code ~= 0 or read_error then
				vim.notify(read_error or vim.trim(result.stderr), vim.log.levels.ERROR)
				return
			end
			if size > max_total then
				return vim.notify("Git output exceeds 12 MiB. Use a file or hunk diff.", vim.log.levels.WARN)
			end
			done(table.concat(chunks))
		end)
	)
end

local function with_head(dir, done)
	-- An unborn repository has no baseline tree.
	vim.system(
		{ "git", "-C", dir, "rev-parse", "--verify", "--quiet", "HEAD" },
		{},
		vim.schedule_wrap(function(result)
			if result.code == 0 or result.code == 1 then
				done(vim.trim(result.stdout))
			else
				vim.notify(result.stderr, vim.log.levels.ERROR)
			end
		end)
	)
end

local function paths(output)
	return vim.split(output, "\0", { plain = true, trimempty = true })
end

-- Only pre-existing edits need copies. Clean files can be compared to the saved commit.
-- Keep these local to this Neovim process; never write the index or create a stash.
local function read_text(dir, path)
	local file = dir .. "/" .. path
	local stat, _, code = vim.uv.fs_lstat(file)
	if not stat then
		return code == "ENOENT" and missing or false
	end
	if stat.type ~= "file" or stat.size > max_file or not vim.fs.relpath(dir, vim.uv.fs_realpath(file) or "") then
		return false
	end
	local fd = io.open(file, "rb")
	if not fd then
		return false
	end
	local text = fd:read(max_file + 1) or ""
	fd:close()
	if #text > max_file or text:find("\0", 1, true) then
		return false
	end
	return text
end

local function untracked(dir, base, done)
	local args = { "ls-files", "-z", "--others", "--exclude-standard" }
	if base == "" then
		table.insert(args, "--cached")
	end
	git(dir, args, function(out)
		done(paths(out))
	end)
end

local function snapshot(dir)
	with_head(dir, function(base)
		local function capture(files)
			untracked(dir, base, function(extra)
				vim.list_extend(files, extra)
				if #files > 500 then
					return vim.notify(
						"Over 500 changed files; narrow the working tree before taking a snapshot.",
						vim.log.levels.WARN
					)
				end
				local saved, bytes, skipped = {}, 0, 0
				for _, path in ipairs(files) do
					local text = read_text(dir, path)
					bytes = bytes + (type(text) == "string" and #text or 0)
					if bytes > max_total then
						return vim.notify("Snapshot exceeds 12 MiB. No snapshot taken.", vim.log.levels.WARN)
					end
					saved[path] = text
					if not text then
						skipped = skipped + 1
					end
				end
				snapshots[dir] = { base = base, files = saved }
				vim.notify(("Snapshot ready: %d changed files, %d skipped (disk state only)"):format(#files, skipped))
			end)
		end
		if base == "" then
			return capture({})
		end
		git(dir, { "diff", "--no-renames", "--name-only", "-z", base, "--" }, function(out)
			capture(paths(out))
		end)
	end)
end

local function display(title, text)
	if text == "" then
		return vim.notify("No changes: " .. title)
	end
	vim.cmd.tabnew()
	local buf = vim.api.nvim_get_current_buf()
	vim.bo[buf].buftype = "nofile"
	vim.bo[buf].bufhidden = "wipe"
	vim.bo[buf].swapfile = false
	vim.bo[buf].modeline = false
	vim.api.nvim_buf_set_name(buf, ("review://%s/%d"):format(title, buf))
	vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.split(text, "\n", { plain = true }))
	vim.bo[buf].filetype = "diff"
	vim.bo[buf].modifiable = false
end

local function review(dir, saved)
	local function compare(base)
		local old = saved and saved.files or {}
		local args = { "diff", "--no-ext-diff", "--no-textconv", "--no-color", "--no-renames", base, "--" }
		for path in pairs(old) do
			table.insert(args, ":(exclude,literal)" .. path)
		end
		local function append_local(diff)
			untracked(dir, base, function(extra)
				local files = vim.deepcopy(old)
				for _, path in ipairs(extra) do
					if files[path] == nil then
						files[path] = missing
					end
				end
				local parts, size = { diff }, #diff
				local names = vim.tbl_keys(files)
				table.sort(names)
				for i, path in ipairs(names) do
					if i > 500 or size > max_total then
						size = max_total + 1
						break
					end
					local before, after = files[path], read_text(dir, path)
					if not before or not after then
						table.insert(parts, "Skipped binary, large or inaccessible file: " .. path .. "\n")
					elseif before ~= after then
						local from = before == missing and "/dev/null" or "a/" .. path
						local to = after == missing and "/dev/null" or "b/" .. path
						local patch = vim.text.diff(
							before == missing and "" or before,
							after == missing and "" or after,
							{ ctxlen = 3 }
						)
						table.insert(parts, ("--- %s\n+++ %s\n%s"):format(from, to, patch))
						size = size + #patch
					end
				end
				local text = table.concat(parts)
				if size > max_total or #text > max_total then
					text = text:sub(1, max_total) .. "\n[Review truncated: size or file limit]"
				end
				display(saved and "snapshot" or "working-tree", text)
			end)
		end
		if base == "" then
			return append_local("")
		end
		git(dir, args, append_local)
	end
	if saved then
		compare(saved.base)
	else
		with_head(dir, compare)
	end
end

local function worktrees(dir)
	git(dir, { "worktree", "list", "--porcelain", "-z" }, function(out)
		local choices = {}
		for _, field in ipairs(paths(out)) do
			local path = field:match("^worktree (.+)")
			if path and vim.fn.isdirectory(path) == 1 then
				table.insert(choices, path)
			end
		end
		vim.ui.select(choices, { prompt = "Open worktree in new tab" }, function(path)
			if not path then
				return
			end
			vim.cmd.tabnew()
			vim.cmd.tcd(vim.fn.fnameescape(path))
			require("telescope.builtin").find_files({ cwd = path })
		end)
	end)
end

function M.setup()
	local function bind(key, desc, action)
		vim.keymap.set("n", "<leader>" .. key, function()
			local dir = root()
			if not dir then
				return vim.notify("No Git worktree", vim.log.levels.WARN)
			end
			action(dir)
		end, { desc = desc })
	end
	bind("As", "Snapshot working tree", snapshot)
	bind("Ad", "Review working tree", review)
	bind("Ar", "Review since snapshot", function(dir)
		if not snapshots[dir] then
			return vim.notify("Take a snapshot first with <leader>As")
		end
		review(dir, snapshots[dir])
	end)
	bind("gw", "Switch worktree in new tab", worktrees)
	bind("gh", "List all hunks for ]q and [q", function()
		require("gitsigns").setqflist("all")
	end)
end

return M
