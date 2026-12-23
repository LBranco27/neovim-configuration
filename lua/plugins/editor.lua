return {
	{
		"ThePrimeagen/harpoon",
		branch = "harpoon2",
		dependencies = { "nvim-lua/plenary.nvim" },
		config = function()
			require("features.harpoon")
		end,
	},
	{ "mbbill/undotree", cmd = "UndotreeToggle" },
	{
		"lewis6991/gitsigns.nvim",
		config = function()
			require("features.git")
		end,
	},
	{ "tpope/vim-fugitive" },
	{ "tpope/vim-sleuth" },
	{ "nvim-telescope/telescope.nvim", cmd = "Telescope", dependencies = { "nvim-lua/plenary.nvim" } },
	{
		"nvim-treesitter/nvim-treesitter",
		branch = "main",
		build = ":TSUpdate",
		dependencies = { "nvim-treesitter/nvim-treesitter-textobjects" },
		config = function()
			require("features.treesitter")
		end,
	},
	{
		"akinsho/toggleterm.nvim",
		version = "*",
		cmd = "ToggleTerm",
		opts = {},
		keys = {
			{ "<C-t>", "<cmd>ToggleTerm direction=float<CR>", desc = "Floating terminal" },
			{ "<C-t>", "<cmd>ToggleTerm<CR>", mode = "t" },
		},
	},
	{ "kkoomen/vim-doge", build = ":call doge#install()" },
	{ "aklt/plantuml-syntax" },
	{
		"akinsho/git-conflict.nvim",
		version = "*",
		config = function()
			require("git-conflict").setup({
				default_mappings = {
					ours = "co",
					theirs = "ct",
					both = "cb",
					none = "c0",
					next = "]x",
					prev = "[x",
				},
				default_commands = true,
				disable_diagnostics = false,
				list_opener = "copen",
				highlights = {
					incoming = "DiffAdd",
					current = "DiffText",
				},
			})
		end,
	},
}
