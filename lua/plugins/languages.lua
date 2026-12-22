return {
	{ "Vimjas/vim-python-pep8-indent", ft = "python" },
	{
		"lervag/vimtex",
		lazy = false,
		init = function()
			vim.g.vimtex_view_method = "zathura"
		end,
	},
	{
		"OmniSharp/omnisharp-vim",
		ft = "cs",
		init = function()
			require("languages.csharp")
		end,
	},
	{ "linux-cultist/venv-selector.nvim", ft = "python", cmd = "VenvSelect", opts = {} },
}
