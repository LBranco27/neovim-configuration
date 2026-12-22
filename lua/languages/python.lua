local M = {}

function M.setup(on_attach)
	vim.lsp.config("ruff", {
		on_attach = function(client, bufnr)
			on_attach(client, bufnr)
			client.server_capabilities.completionProvider = nil
		end,
	})
	vim.lsp.config("pyright", {
		on_attach = on_attach,
		settings = {
			python = { analysis = { autoImportCompletions = true, typeCheckingMode = "basic" } },
		},
	})
	vim.lsp.enable({ "ruff", "pyright" })
end

return M
