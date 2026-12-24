local M = {}

local function nearest_venv(path)
	return vim.fs.find(".venv", { path = path, upward = true })[1]
end

-- Programs started from Neovim use the .venv of the current directory, if there is one.
local function follow_venv()
	local path = vim.env.PATH
	local function update()
		local venv = nearest_venv()
		vim.env.PATH = venv and venv .. "/bin:" .. path or path
	end
	update()
	vim.api.nvim_create_autocmd("DirChanged", { callback = update })
end

function M.setup()
	-- An environment activated before starting Neovim stays in use.
	if not vim.env.VIRTUAL_ENV then
		follow_venv()
	end
	vim.lsp.config("ruff", {
		on_attach = function(client)
			client.server_capabilities.completionProvider = nil
		end,
	})
	vim.lsp.config("ty", {
		-- Worktrees have their own .venv, whichever one Neovim was started from.
		before_init = function(_, config)
			local venv = nearest_venv(config.root_dir)
			config.settings = venv and { ty = { configuration = { environment = { python = venv } } } }
		end,
		on_attach = function(client)
			-- Tree-sitter gives constants and attributes their own colors; ty does not.
			client.server_capabilities.semanticTokensProvider = nil
		end,
	})
	-- The alternative to ty: enable one of them.
	vim.lsp.config("pyright", {
		before_init = function(_, config)
			local venv = nearest_venv(config.root_dir)
			if venv then
				config.settings.python.pythonPath = venv .. "/bin/python"
			end
		end,
		settings = {
			python = { analysis = { autoImportCompletions = true, typeCheckingMode = "basic" } },
		},
	})
	vim.lsp.enable({ "ruff", "ty" })
end

return M
