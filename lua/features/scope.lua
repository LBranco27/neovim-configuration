local M = {}

-- Cache the enclosing names while the cursor stays on the same line.
function M.current()
	if vim.bo.buftype ~= "" or not vim.treesitter.highlighter.active[vim.api.nvim_get_current_buf()] then
		return ""
	end
	local line, tick = vim.fn.line("."), vim.b.changedtick
	local cached = vim.b.scope_label
	if cached and cached.line == line and cached.tick == tick then
		return cached.text
	end
	local node = vim.treesitter.get_node()
	if not node then
		return ""
	end
	local names = {}
	while node do
		local kind = node:type()
		if kind:find("function") or kind:find("class") or kind:find("method") or kind == "impl_item" then
			local name = node:field("name")[1] or node:field("type")[1]
			if name then
				table.insert(names, 1, vim.treesitter.get_node_text(name, 0))
			end
		end
		node = node:parent()
	end
	local text = table.concat(names, " › "):gsub("%%", "%%%%")
	vim.b.scope_label = { line = line, tick = tick, text = text }
	return text
end

return M
