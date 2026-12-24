return {
	{
		"mason-org/mason.nvim",
		build = ":MasonUpdate",
		opts = {
			-- Tools from an active project environment win over Mason's.
			PATH = "append",
			-- The global pip index is private and its login expires.
			pip = { install_args = { "--index-url", "https://pypi.org/simple" } },
		},
	},
	{
		"neovim/nvim-lspconfig",
		dependencies = { "mason-org/mason.nvim", "hrsh7th/cmp-nvim-lsp" },
		config = function()
			require("languages.lsp")
		end,
	},
	{
		"folke/lazydev.nvim",
		ft = "lua",
		opts = { library = { { path = "snacks.nvim", words = { "Snacks" } } } },
	},
	{
		"stevearc/conform.nvim",
		event = { "BufReadPre", "BufNewFile" },
		cmd = "ConformInfo",
		opts = {
			-- A project's Prettier config takes precedence over this width.
			formatters = { prettier = { prepend_args = { "--tab-width", "4", "--config-precedence", "prefer-file" } } },
			formatters_by_ft = {
				python = { "ruff_organize_imports", "ruff_format" },
				lua = { "stylua" },
				gdscript = { "gdformat" },
			},
			format_after_save = function(buf)
				if vim.bo[buf].filetype == "bigfile" or vim.api.nvim_buf_get_name(buf):lower():match("%.tscn$") then
					return
				end
				return { lsp_format = "fallback" }
			end,
		},
		init = function()
			vim.api.nvim_create_user_command("Prettier", function()
				require("conform").format({ formatters = { "prettier" }, async = true })
			end, { desc = "Format buffer with Prettier" })
		end,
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
