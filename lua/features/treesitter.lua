local parsers = {
	"python",
	"lua",
	"bash",
	"json",
	"yaml",
	"toml",
	"html",
	"markdown",
	"markdown_inline",
	"regex",
	"vimdoc",
	"vim",
	"gdscript",
	"javascript",
	"typescript",
	"tsx",
	"rust",
	"java",
	"c_sharp",
}

vim.api.nvim_create_user_command("InstallParsers", function()
	local missing = vim.tbl_filter(function(lang)
		return #vim.api.nvim_get_runtime_file("parser/" .. lang .. ".so", false) == 0
			or #vim.api.nvim_get_runtime_file("queries/" .. lang .. "/highlights.scm", false) == 0
	end, parsers)
	if #missing == 0 then
		return vim.notify("All configured parsers and highlights are available")
	end
	require("nvim-treesitter").install(missing, { force = true, summary = true })
end, { desc = "Install missing project parsers" })

require("nvim-treesitter-textobjects").setup({ select = { lookahead = true }, move = { set_jumps = true } })

vim.api.nvim_create_autocmd("FileType", {
	pattern = { "gd", "gdscript3" },
	callback = function(args)
		vim.bo[args.buf].filetype = "gdscript"
	end,
})

vim.api.nvim_create_autocmd("FileType", {
	pattern = {
		"python",
		"lua",
		"sh",
		"bash",
		"json",
		"yaml",
		"toml",
		"html",
		"markdown",
		"vim",
		"help",
		"gdscript",
		"javascript",
		"javascriptreact",
		"typescript",
		"typescriptreact",
		"java",
		"rust",
		"cs",
	},
	callback = function(args)
		local lang = vim.treesitter.language.get_lang(args.match)
		if not lang or not vim.treesitter.language.add(lang) then
			return
		end
		vim.treesitter.start(args.buf, lang)
		if not vim.treesitter.query.get(lang, "textobjects") then
			return
		end
		for key, capture in pairs({
			af = "@function.outer",
			["if"] = "@function.inner",
			ac = "@class.outer",
			ic = "@class.inner",
		}) do
			vim.keymap.set({ "x", "o" }, key, function()
				require("nvim-treesitter-textobjects.select").select_textobject(capture, "textobjects")
			end, { buffer = args.buf, desc = capture })
		end
		-- Leave the diff, Gitsigns and built-in file motions alone.
		for key, kind in pairs({ f = "function", c = "class" }) do
			for direction, prefix in pairs({ next = "n", previous = "p" }) do
				for edge, suffix in pairs({ start = key, ["end"] = key:upper() }) do
					vim.keymap.set({ "n", "x", "o" }, "<leader>j" .. prefix .. suffix, function()
						require("nvim-treesitter-textobjects.move")["goto_" .. direction .. "_" .. edge](
							"@" .. kind .. ".outer",
							"textobjects"
						)
					end, { buffer = args.buf, desc = direction .. " " .. kind .. " " .. edge })
				end
			end
		end
	end,
})
