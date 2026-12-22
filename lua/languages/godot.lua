local M = {}
local api = vim.api
local function project(buf)
	return vim.fs.root(buf or 0, "project.godot")
end

local function choose(root, files)
	local function open(path)
		if path then
			vim.cmd.edit(vim.fn.fnameescape(root .. "/" .. path))
		end
	end
	if #files == 0 then
		return vim.notify("No related scene or script found")
	end
	if #files == 1 then
		return open(files[1])
	end
	vim.ui.select(files, { prompt = "Related files" }, open)
end

local function related(root)
	local name = api.nvim_buf_get_name(0)
	if name:match("%.tscn$") then
		local scripts = {}
		for _, line in ipairs(api.nvim_buf_get_lines(0, 0, -1, false)) do
			local path = line:match('^%[ext_resource .-path="res://(.-%.gd)"')
			if path and vim.fs.relpath(root, vim.fs.normalize(root .. "/" .. path)) then
				table.insert(scripts, path)
			end
		end
		return choose(root, scripts)
	end
	if not name:match("%.gd$") then
		return vim.notify("Open a GDScript or text scene first")
	end
	if vim.fn.executable("rg") == 0 then
		return vim.notify("Scene lookup requires ripgrep", vim.log.levels.WARN)
	end
	local reference = '"res://' .. vim.fs.relpath(root, name) .. '"'
	vim.system(
		{ "rg", "-l", "-0", "-F", "-g", "*.tscn", "-g", "!.godot/**", "--", reference, "." },
		{ cwd = root },
		vim.schedule_wrap(function(result)
			if result.code > 1 then
				return vim.notify(result.stderr, vim.log.levels.ERROR)
			end
			choose(root, vim.split(result.stdout, "\0", { plain = true, trimempty = true }))
		end)
	)
end

local function pick(root, kind)
	local patterns =
		{ scripts = { "*.gd" }, scenes = { "*.tscn", "*.scn" }, resources = { "*.tres", "*.res", "*.gdshader" } }
	if vim.fn.executable("rg") == 0 then
		return vim.notify("Godot file search requires ripgrep", vim.log.levels.WARN)
	end
	local cmd = { "rg", "--files" }
	for _, glob in ipairs(patterns[kind]) do
		vim.list_extend(cmd, { "-g", glob })
	end
	vim.list_extend(cmd, { "-g", "!.godot/**" })
	require("telescope.builtin").find_files({ cwd = root, find_command = cmd, prompt_title = "Godot " .. kind })
end

local running
local function launch(root, scene)
	if running then
		return vim.notify("A Godot run is already active")
	end
	if vim.fn.executable("godot") == 0 then
		return vim.notify("Godot executable missing from PATH", vim.log.levels.WARN)
	end
	local cmd = { "godot", "--path", root }
	if scene then
		local name = api.nvim_buf_get_name(0)
		if not name:match("%.tscn$") then
			return vim.notify("Open a .tscn file to run it")
		end
		table.insert(cmd, "res://" .. vim.fs.relpath(root, name))
	end
	local last, results, tail = "", {}, {}
	local function line(text)
		text = text:gsub("\27%[[%d;]*m", "")
		if text:match("ERROR:") or text:match("WARNING:") then
			last = vim.trim(text)
		end
		local file, row = text:match("res://(.-):(%d+)")
		if file and #results < 500 and vim.fs.relpath(root, vim.fs.normalize(root .. "/" .. file)) then
			table.insert(results, {
				filename = root .. "/" .. file,
				lnum = tonumber(row),
				text = last ~= "" and last or vim.trim(text),
				type = last:match("WARNING") and "W" or "E",
			})
		end
		if text ~= "" then
			table.insert(tail, text)
			if #tail > 8 then
				table.remove(tail, 1)
			end
		end
	end
	local function stream()
		local rest = ""
		return vim.schedule_wrap(function(_, chunk)
			local lines = vim.split(rest .. (chunk or "\n"), "\n", { plain = true })
			rest = table.remove(lines)
			for _, text in ipairs(lines) do
				line(text)
			end
		end)
	end
	running = vim.system(
		cmd,
		{ cwd = root, text = true, stdout = stream(), stderr = stream() },
		vim.schedule_wrap(function(result)
			running = nil
			if #results > 0 then
				vim.fn.setqflist({}, " ", { title = "Godot: " .. root, items = results })
				vim.cmd.copen()
			elseif result.code ~= 0 then
				vim.notify("Godot exited: " .. result.code .. "\n" .. table.concat(tail, "\n"), vim.log.levels.WARN)
			else
				vim.notify("Godot run finished")
			end
		end)
	)
end

-- Godot owns the language server. Probe only while a loaded script lacks a client.
local pending = false
local function reconnect()
	if pending or vim.v.exiting ~= vim.NIL then
		return
	end
	local waiting = {}
	for _, buf in ipairs(api.nvim_list_bufs()) do
		if
			api.nvim_buf_is_loaded(buf)
			and vim.bo[buf].filetype == "gdscript"
			and project(buf)
			and #vim.lsp.get_clients({ name = "gdscript", bufnr = buf }) == 0
		then
			table.insert(waiting, buf)
		end
	end
	if #waiting == 0 then
		return
	end
	pending = true
	local socket = assert(vim.uv.new_tcp())
	socket:connect(
		"127.0.0.1",
		tonumber(vim.env.GDScript_Port) or 6005,
		vim.schedule_wrap(function(err)
			socket:close()
			if not err then
				for _, buf in ipairs(waiting) do
					if api.nvim_buf_is_loaded(buf) and vim.bo[buf].filetype == "gdscript" then
						local config = vim.deepcopy(vim.lsp.config.gdscript)
						config.root_dir = project(buf)
						-- A reset can leave a client registered even though its socket is dead.
						local id
						config.on_error = function(code)
							if code ~= vim.lsp.rpc.client_errors.READ_ERROR then
								return
							end
							vim.schedule(function()
								local client = id and vim.lsp.get_client_by_id(id)
								if client then
									client:stop(true)
								end
							end)
						end
						id = vim.lsp.start(config, { bufnr = buf })
					end
				end
			end
			vim.defer_fn(function()
				pending = false
				reconnect()
			end, 3000)
		end)
	)
end

function M.setup()
	api.nvim_create_autocmd("FileType", { pattern = "gdscript", callback = reconnect })
	api.nvim_create_autocmd("LspDetach", {
		callback = function(args)
			if vim.bo[args.buf].filetype == "gdscript" then
				vim.defer_fn(reconnect, 1000)
			end
		end,
	})
	local function bind(key, label, fn)
		vim.keymap.set("n", "<leader>G" .. key, function()
			local root = project()
			if not root and (api.nvim_buf_get_name(0) == "" or vim.bo.buftype ~= "") then
				root = vim.fs.root(vim.fn.getcwd(), "project.godot")
			end
			if not root then
				return vim.notify("No project.godot found")
			end
			fn(root)
		end, { desc = label })
	end
	bind("a", "Alternate scene or script", related)
	bind("p", "Run Godot project", function(root)
		launch(root, false)
	end)
	bind("r", "Run current scene", function(root)
		launch(root, true)
	end)
	bind("s", "Find scenes", function(root)
		pick(root, "scenes")
	end)
	bind("g", "Find scripts", function(root)
		pick(root, "scripts")
	end)
	bind("f", "Find resources", function(root)
		pick(root, "resources")
	end)
	bind("d", "Godot class documentation", function()
		local word = vim.fn.expand("<cword>")
		if word:match("^[%w_]+$") then
			vim.ui.open("https://docs.godotengine.org/en/stable/classes/class_" .. word:lower() .. ".html")
		end
	end)
end

return M
