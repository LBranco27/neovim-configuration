return {
	{
		"hrsh7th/nvim-cmp",
		event = { "InsertEnter", "CmdlineEnter" },
		dependencies = {
			"hrsh7th/cmp-buffer",
			"hrsh7th/cmp-path",
			"hrsh7th/cmp-cmdline",
			"hrsh7th/cmp-nvim-lua",
			"L3MON4D3/LuaSnip",
			"saadparwaiz1/cmp_luasnip",
			"onsails/lspkind.nvim",
		},
		config = function()
			require("features.completion")
		end,
	},
	{ "hrsh7th/cmp-nvim-lsp" },
	{ "kylechui/nvim-surround", version = "*", config = true },
	{ "numToStr/Comment.nvim", config = true },
	{
		"prettier/vim-prettier",
		ft = {
			"javascript",
			"typescript",
			"css",
			"less",
			"scss",
			"json",
			"graphql",
			"markdown",
			"vue",
			"svelte",
			"yaml",
			"html",
		},
		build = "yarn install --frozen-lockfile --production",
	},
	{ "maxmellon/vim-jsx-pretty", ft = { "javascriptreact", "typescriptreact" } },
	{ "yuezk/vim-js", ft = { "javascript", "javascriptreact", "typescriptreact" } },
}
