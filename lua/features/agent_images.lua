-- Neovim's terminal ignores kitty graphics. Passes the images Claude and OpenCode draw to kitty.
-- Placeholder cells: https://sw.kovidgoyal.net/kitty/graphics-protocol/#unicode-placeholders
local M = {}

local placeholder = vim.fn.nr2char(0x10EEEE)
-- Combining marks that number the placeholder rows.
local row_marks = vim.split(
	[[
	0305 030D 030E 0310 0312 033D 033E 033F 0346 034A 034B 034C 0350 0351 0352 0357 035B 0363 0364 0365
	0366 0367 0368 0369 036A 036B 036C 036D 036E 036F 0483 0484 0485 0486 0487 0592 0593 0594 0595 0597
	0598 0599 059C 059D 059E 059F 05A0 05A1 05A8 05A9 05AB 05AC 05AF 05C4 0610 0611 0612 0613 0614 0615
	0616 0617 0657 0658 0659 065A 065B 065D 065E 06D6 06D7 06D8 06D9 06DA 06DB 06DC 06DF 06E0 06E1 06E2
	06E4 06E7 06E8 06EB 06EC 0730 0732 0733 0735 0736 073A 073D 073F 0740 0741 0743 0745 0747 0749 074A
]],
	"%s+",
	{ trimempty = true }
)

local function image_namespace(id)
	return vim.api.nvim_create_namespace("agent_image_" .. id)
end

---Covers the image's cells with placeholders, so it follows splits, floats and hidden windows.
local function show_image(buf, id, cursor, rows, columns)
	local namespace, highlight = image_namespace(id), "AgentImage" .. id
	vim.api.nvim_buf_clear_namespace(buf, namespace, 0, -1)
	-- Kitty reads the image id from the text color.
	vim.api.nvim_set_hl(0, highlight, { fg = id })
	for row = 1, math.min(rows, #row_marks) do
		local cells = placeholder .. vim.fn.nr2char(tonumber(row_marks[row], 16)) .. placeholder:rep(columns - 1)
		vim.api.nvim_buf_set_extmark(buf, namespace, cursor[1] + row - 2, 0, {
			virt_text = { { cells, highlight } },
			virt_text_win_col = cursor[2],
			strict = false,
		})
	end
end

local function pass_to_kitty(args)
	local control, payload = args.data.sequence:match("^\27_G([^;]*)(.*)")
	local keys = {}
	for key, value in control:gmatch("(%a)=([^,]*)") do
		keys[key] = value
	end
	if keys.a == "q" then
		return vim.api.nvim_chan_send(vim.bo[args.buf].channel, ("\27_Gi=%s;OK\27\\"):format(keys.i))
	end
	if keys.i then
		-- A text color holds 24 bits; OpenCode uses 32-bit ids.
		local id = tonumber(keys.i) % 2 ^ 24
		control = control:gsub("i=%d+", "i=" .. id)
		if keys.a == "d" then
			vim.api.nvim_buf_clear_namespace(args.buf, image_namespace(id), 0, -1)
		elseif keys.a == "p" and not keys.U then
			-- OpenCode places images at the cursor. Claude already writes placeholders.
			show_image(args.buf, id, args.data.cursor, tonumber(keys.r), tonumber(keys.c))
			control = control .. ",U=1"
		end
	end
	vim.api.nvim_ui_send("\27_G" .. control .. payload .. "\27\\")
end

---@param is_agent_terminal fun(buf: integer): boolean
function M.setup(is_agent_terminal)
	vim.api.nvim_create_autocmd("TermRequest", {
		callback = function(args)
			if vim.startswith(args.data.sequence, "\27_G") and is_agent_terminal(args.buf) then
				pass_to_kitty(args)
			end
		end,
	})
end

return M
