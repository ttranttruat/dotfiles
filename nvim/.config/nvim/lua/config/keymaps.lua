local map = require("config.util").map

map("n", "<leader>w", "<cmd>write<CR>", "Write buffer")
map("n", "<leader>q", "<cmd>quit<CR>", "Quit window")

map("n", "<leader>bd", function()
	require("ui.bufferline").close()
end, "Close buffer (keep the window)")

map("n", "<leader>d", vim.diagnostic.open_float, "Line diagnostics")

map("n", "<leader>f", function()
	require("config.format").format()
end, "Format buffer")

-- "x" (Visual only), not "v": Select mode is used by snippet placeholders.
map("x", "<", "<gv", "Decrease indentation")
map("x", ">", ">gv", "Increase indentation")

-- <expr> so the work is decided at key-press time: the count is clamped to the
-- lines available (no E16), and the moved lines are re-indented only when the
-- buffer has an indent method (`=` would otherwise C-indent markdown, yaml...).
-- `:<C-u>` instead of <Cmd>: the '< and '> marks are only updated when Visual mode is left.
---@param down boolean
---@return fun(): string
local function move_selection(down)
	return function()
		local first, last = vim.fn.line("v"), vim.fn.line(".")
		if first > last then
			first, last = last, first
		end

		local count = vim.v.count1
		count = down and math.min(count, vim.fn.line("$") - last) or math.min(count, first - 1)
		if count < 1 then
			return ""
		end

		local can_indent = vim.bo.indentexpr ~= "" or vim.bo.cindent or vim.bo.lisp
		local range = down and ("'<,'>move '>+" .. count) or ("'<,'>move '<-" .. (count + 1))
		return ":<C-u>" .. range .. "<CR>gv" .. (can_indent and "=gv" or "")
	end
end

map("x", "<C-j>", move_selection(true), "Move selection down", { expr = true, replace_keycodes = true })
map("x", "<C-k>", move_selection(false), "Move selection up", { expr = true, replace_keycodes = true })
