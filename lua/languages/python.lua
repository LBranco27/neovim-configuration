local M = {}

function M.setup()
	vim.lsp.config("ruff", {
		on_attach = function(client)
			client.server_capabilities.completionProvider = nil
		end,
	})
	vim.lsp.config("pyright", {
		-- Worktrees have their own .venv, whichever one Neovim was started from.
		before_init = function(_, config)
			local venv = config.root_dir and vim.fs.find(".venv", { path = config.root_dir, upward = true })[1]
			if venv then
				config.settings.python.pythonPath = venv .. "/bin/python"
			end
		end,
		settings = {
			python = { analysis = { autoImportCompletions = true, typeCheckingMode = "basic" } },
		},
	})
	vim.lsp.enable({ "ruff", "pyright" })
end

return M
