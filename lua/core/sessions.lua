-- Only store paths, layout and cursor positions. Never replay shell commands or terminal jobs.
local api = vim.api
local root = vim.fs.root(vim.fn.getcwd(), ".git")
local path = root and (vim.fn.stdpath("state") .. "/project-" .. vim.fn.sha256(root) .. ".json")
local automatic = path and vim.fn.argc() == 0 and #api.nvim_list_uis() > 0

local function file(buf)
	if vim.bo[buf].buftype ~= "" or not vim.bo[buf].buflisted then
		return
	end
	local name = api.nvim_buf_get_name(buf)
	if vim.fs.relpath(root, name) and vim.fn.filereadable(name) == 1 then
		return name
	end
end

local function capture(layout)
	local kind, value = unpack(layout)
	if kind == "leaf" then
		local name = file(api.nvim_win_get_buf(value))
		if name then
			return { file = name, cursor = api.nvim_win_get_cursor(value), active = value == api.nvim_get_current_win() }
		end
		return
	end
	local children = {}
	for _, child in ipairs(value) do
		local item = capture(child)
		if item then
			table.insert(children, item)
		end
	end
	if #children == 1 then
		return children[1]
	end
	if #children > 0 then
		return { kind = kind, children = children }
	end
end

local function save()
	if not path then
		return
	end
	local state = { files = {}, tabs = {} }
	for _, buf in ipairs(api.nvim_list_bufs()) do
		local name = file(buf)
		if name then
			table.insert(state.files, name)
		end
	end
	for index in ipairs(api.nvim_list_tabpages()) do
		local layout = capture(vim.fn.winlayout(index))
		if layout then
			table.insert(state.tabs, layout)
		end
	end
	if #state.files == 0 then
		return
	end
	local tmp = path .. "." .. vim.fn.getpid()
	if vim.fn.writefile({ vim.json.encode(state) }, tmp) == 0 then
		assert(vim.uv.fs_rename(tmp, path))
	end
end

local function restore()
	if not path or vim.fn.filereadable(path) == 0 then
		return
	end
	local state = vim.json.decode(table.concat(vim.fn.readfile(path), "\n"))
	local buffers, focus = {}, nil
	for _, name in ipairs(state.files) do
		if vim.fs.relpath(root, name) and vim.fn.filereadable(name) == 1 then
			local buf = vim.fn.bufadd(name)
			vim.bo[buf].buflisted = true
			buffers[name] = buf
		end
	end
	local function available(node)
		if node.file then
			return buffers[node.file] ~= nil
		end
		node.children = vim.tbl_filter(available, node.children)
		return #node.children > 0
	end
	local function populate(node)
		if node.file then
			api.nvim_win_set_buf(0, buffers[node.file])
			api.nvim_win_set_cursor(0, { math.min(node.cursor[1], api.nvim_buf_line_count(0)), node.cursor[2] })
			if node.active then
				focus = api.nvim_get_current_win()
			end
			return
		end
		local wins = { api.nvim_get_current_win() }
		for _ = 2, #node.children do
			vim.cmd(node.kind == "row" and "rightbelow vsplit" or "rightbelow split")
			table.insert(wins, api.nvim_get_current_win())
		end
		for i, child in ipairs(node.children) do
			api.nvim_set_current_win(wins[i])
			populate(child)
		end
	end
	for i, tab in ipairs(vim.tbl_filter(available, state.tabs)) do
		if i > 1 then
			vim.cmd.tabnew()
		end
		populate(tab)
	end
	if focus then
		api.nvim_set_current_win(focus)
	end
end

api.nvim_create_user_command("ProjectSave", save, { desc = "Save this project's file layout" })
api.nvim_create_user_command("ProjectRestore", function()
	if vim.bo.modified then
		return vim.notify("Save your edits before restoring")
	end
	restore()
end, { desc = "Restore this project's file layout" })

api.nvim_create_autocmd("VimEnter", {
	nested = true,
	callback = function()
		-- The tree would keep Neovim open after :wq on a commit message, a diff or piped text.
		if #api.nvim_list_uis() == 0 or api.nvim_buf_get_name(0) ~= "" or vim.bo.modified then
			return
		end
		if automatic and vim.v.this_session == "" then
			local ok, err = pcall(restore)
			if not ok then
				vim.notify("Project session: " .. tostring(err), vim.log.levels.WARN)
			else
				api.nvim_create_autocmd("VimLeavePre", { callback = save })
			end
		end
		local win = api.nvim_get_current_win()
		require("nvim-tree.api").tree.open()
		if api.nvim_win_is_valid(win) then
			api.nvim_set_current_win(win)
		end
	end,
})
