local cmp = require("cmp")
local lspkind = require("lspkind")
local default_enabled = require("cmp.config.default")().enabled

cmp.setup({
	enabled = function()
		return vim.b.completion ~= false and default_enabled()
	end,
	formatting = {
		format = lspkind.cmp_format({ mode = "symbol_text", maxwidth = 50 }),
	},
	mapping = cmp.mapping.preset.insert({
		["<C-b>"] = cmp.mapping.scroll_docs(-4),
		["<C-f>"] = cmp.mapping.scroll_docs(4),
		["<C-Space>"] = cmp.mapping.complete({}),
		["<C-y>"] = cmp.mapping.confirm({
			behavior = cmp.ConfirmBehavior.Insert,
			select = true,
		}),
		["<S-Tab>"] = cmp.mapping(function(fallback)
			if cmp.visible() then
				cmp.select_prev_item()
			else
				fallback()
			end
		end, { "i", "s" }),
	}),
	sources = cmp.config.sources({
		{ name = "lazydev", group_index = 0 },
		{ name = "nvim_lsp", priority = 1000 },
		{ name = "buffer", priority = 500 },
		{ name = "path", priority = 250 },
	}),
})

cmp.setup.cmdline(":", {
	mapping = cmp.mapping.preset.cmdline(),
	sources = cmp.config.sources({
		{ name = "path" },
	}, {
		{ name = "cmdline" },
	}),
})
