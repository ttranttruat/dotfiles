--- lua/config/keymaps.lua
---
--- Global keymaps that do not depend on any plugin. (<leader>bd calls the
--- first-party ui.bufferline module, lazily, when pressed.)
--- Requires config.options to be loaded first (it sets <leader>).
---
--- Overview
---   Normal    <leader>w      write the current buffer
---   Normal    <leader>q      quit the current window
---   Normal    <leader>bd     close the current buffer, keep the window
---   Visual    <  /  >        shift selection left / right and keep it selected
---   Visual    <C-j> / <C-k>  move the selected lines down / up
---
--- Conventions
---   * Every mapping has a `desc` so it shows up in :map and in which-key style UIs.
---   * `vim.keymap.set` is non-recursive by default, so `noremap` is never needed.
---   * Plugin- and LSP-specific keymaps live next to their plugin (lua/plugins/*.lua,
---     or the LspAttach autocmd), not here.

---@param mode string|string[]
---@param lhs string
---@param rhs string|function
---@param desc string
---@param opts? table  Extra options merged over the defaults.
local function map(mode, lhs, rhs, desc, opts)
	vim.keymap.set(mode, lhs, rhs, vim.tbl_extend("force", { desc = desc, silent = true }, opts or {}))
end

-- ─────────────────────────────────────────────────────────────────────────────
-- Files & windows
-- ─────────────────────────────────────────────────────────────────────────────

map("n", "<leader>w", "<cmd>write<CR>", "Write buffer")
map("n", "<leader>q", "<cmd>quit<CR>", "Quit window")

-- ─────────────────────────────────────────────────────────────────────────────
-- Buffers
-- ─────────────────────────────────────────────────────────────────────────────

-- Safe close: refuses modified buffers and never closes a split window.
-- (Neovim 0.11+ already provides ]b / [b for next / previous buffer.)
map("n", "<leader>bd", function()
	require("ui.bufferline").close()
end, "Close buffer (keep the window)")

-- ─────────────────────────────────────────────────────────────────────────────
-- Indentation
-- ─────────────────────────────────────────────────────────────────────────────

-- Re-select the text after shifting so it can be shifted repeatedly.
-- Uses "x" (Visual only) rather than "v" (Visual + Select), so it does not
-- interfere with snippet placeholders, which use Select mode.
map("x", "<", "<gv", "Decrease indentation")
map("x", ">", ">gv", "Increase indentation")

-- ─────────────────────────────────────────────────────────────────────────────
-- Moving lines
-- ─────────────────────────────────────────────────────────────────────────────

--- Build an <expr> mapping that moves the selected lines up or down.
---
--- Decided at key-press time (hence <expr>):
---   * The count is clamped to the lines available, so moving at the first or
---     last line does nothing instead of raising E16.
---   * The moved lines are re-indented (`=`) only if the buffer has an indent
---     method. Without 'indentexpr', 'cindent' or 'lisp', `=` falls back to
---     C-indenting, which mangles markdown, yaml and plain text.
---
--- The command uses `:<C-u>` (not <Cmd>) on purpose: the '< and '> marks are
--- only updated when Visual mode is left, and `:` leaves it.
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
