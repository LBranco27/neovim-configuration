local M = {}

function M.setup()
	vim.lsp.config("ruff", {
		on_attach = function(client)
			client.server_capabilities.completionProvider = nil
		end,
	})
	vim.lsp.config("pyright", {
		settings = {
			python = { analysis = { autoImportCompletions = true, typeCheckingMode = "basic" } },
		},
	})
	vim.lsp.enable({ "ruff", "pyright" })
end

return M
