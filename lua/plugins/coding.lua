return {
	{
		"hrsh7th/nvim-cmp",
		event = { "InsertEnter", "CmdlineEnter" },
		dependencies = {
			"hrsh7th/cmp-buffer",
			"hrsh7th/cmp-path",
			"hrsh7th/cmp-cmdline",
			"onsails/lspkind.nvim",
		},
		config = function()
			require("features.completion")
		end,
	},
	{ "hrsh7th/cmp-nvim-lsp" },
	{ "kylechui/nvim-surround", version = "*", config = true },
}
