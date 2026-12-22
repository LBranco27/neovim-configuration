return {
	{ "williamboman/mason.nvim", build = ":MasonUpdate", opts = {} },
	{
		"neovim/nvim-lspconfig",
		dependencies = { "williamboman/mason.nvim", "hrsh7th/cmp-nvim-lsp" },
		config = function()
			require("languages.lsp")
		end,
	},
	-- ftplugin/java.lua loads this on attachment without replaying FileType.
	{ "mfussenegger/nvim-jdtls", lazy = true },
	{
		"stevearc/conform.nvim",
		event = { "BufReadPre", "BufNewFile" },
		cmd = "ConformInfo",
		opts = {
			formatters_by_ft = { python = { "ruff_format" }, lua = { "stylua" }, gdscript = { "gdformat" } },
			format_after_save = function(buf)
				if vim.bo[buf].filetype == "bigfile" or vim.api.nvim_buf_get_name(buf):lower():match("%.tscn$") then
					return
				end
				return { lsp_format = "fallback" }
			end,
		},
	},
	{
		"mfussenegger/nvim-lint",
		ft = "gdscript",
		config = function()
			local lint = require("lint")
			lint.linters_by_ft = { gdscript = { "gdlint" } }
			vim.api.nvim_create_autocmd("BufWritePost", {
				pattern = "*.gd",
				callback = function(args)
					if vim.bo[args.buf].filetype == "gdscript" and vim.fn.executable("gdlint") == 1 then
						vim.api.nvim_buf_call(args.buf, function()
							lint.try_lint()
						end)
					end
				end,
			})
		end,
	},
}
