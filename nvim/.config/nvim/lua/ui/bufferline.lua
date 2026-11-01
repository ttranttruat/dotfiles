--- lua/ui/bufferline.lua
---
--- A native, dependency-free bufferline for Neovim (0.10+).
---
--- Features
---   * Clickable tabs: left click switches buffer, middle click closes it.
---   * Clickable close button (✕).
---   * Safe close: never closes a split window, refuses to close modified buffers.
---   * Disambiguates duplicate names by adding parent directories until unique.
---   * Sticky horizontal scrolling when buffers do not fit: the view only moves
---     when the current buffer leaves it, with ‹ › overflow indicators.
---   * Shows a "N/M" tabpage indicator when more than one tabpage exists.
---   * Auto-hides when there is only one listed buffer and one tabpage.
---   * Error-proof: render() is wrapped in pcall, so a bug can never make
---     Neovim disable the 'tabline' option.
---   * Highlights survive `:colorscheme` changes and can be overridden by themes.
---
--- Installation
---   Place this file at:  ~/.config/nvim/lua/ui/bufferline.lua
---   Then, in init.lua (after the colorscheme has been loaded):
---
---       require("ui.bufferline").setup()
---
--- Options (all optional)
---
---       require("ui.bufferline").setup({
---         hide_when_single = true,  -- hide tabline when <= 1 buffer and 1 tabpage
---         modified_icon = "●",
---         close_icon = "✕",
---       })
---
--- Keymaps: none are defined here (a UI module should not own global keys).
--- `<leader>bd` (safe close) is mapped in lua/config/keymaps.lua; Neovim 0.11+
--- already ships `]b` / `[b` for next / previous buffer.
---
--- Public API
---   require("ui.bufferline").close(bufnr?)   safe close
---   require("ui.bufferline").switch(bufnr)
---
--- Highlight groups (linked to built-in groups by default)
---   BufLineActive -> PmenuSel     BufLineInactive -> StatusLineNC
---   BufLineFill   -> Normal       BufLineTab      -> TabLineSel
---
--- Design notes
---   * Click handling uses ONE global function, `UiBufferlineClick`, because the
---     tabline `%@func@` click syntax is only guaranteed to work with plain
---     global function names. The clicked buffer and the clicked part (tab or
---     close button) are encoded in the click id: bufnr * 2 + (0 tab | 1 close).
---   * The tabline expression itself uses `v:lua.require'...'`, which is the
---     documented form for expressions (see :h v:lua).

local M = {}

-- ─────────────────────────────────────────────────────────────────────────────
-- Configuration & state
-- ─────────────────────────────────────────────────────────────────────────────

---@class BufferlineOpts
---@field hide_when_single boolean
---@field modified_icon string
---@field close_icon string
local defaults = {
	hide_when_single = true,
	modified_icon = "●",
	close_icon = "✕",
}

local config = vim.deepcopy(defaults)

local state = {
	anchor_buf = nil, -- last known *listed* current buffer (stable across special buffers)
	first = 1, -- index of the first visible tab when scrolling
	error_reported = false,
}

--- Columns used by the two overflow indicators: " ‹ " (3) + "› " (2).
local INDICATOR_COLS = 5

-- ─────────────────────────────────────────────────────────────────────────────
-- Highlights
-- ─────────────────────────────────────────────────────────────────────────────

--- `default = true` lets a colorscheme define these groups itself and win.
local function apply_highlights()
	local set = vim.api.nvim_set_hl
	set(0, "BufLineActive", { link = "PmenuSel", default = true })
	set(0, "BufLineInactive", { link = "StatusLineNC", default = true })
	set(0, "BufLineFill", { link = "Normal", default = true })
	set(0, "BufLineTab", { link = "TabLineSel", default = true })
end

-- ─────────────────────────────────────────────────────────────────────────────
-- Buffer actions
-- ─────────────────────────────────────────────────────────────────────────────

--- Valid, listed buffer numbers.
---@return integer[]
local function listed_buffers()
	return vim.tbl_filter(function(b)
		return vim.api.nvim_buf_is_valid(b) and vim.bo[b].buflisted
	end, vim.api.nvim_list_bufs())
end

---@param bufnr integer
function M.switch(bufnr)
	if vim.api.nvim_buf_is_valid(bufnr) then
		vim.api.nvim_set_current_buf(bufnr)
	end
end

--- Close a buffer without closing any window that displays it.
---
--- A plain `:bdelete` closes every other window showing the buffer. To avoid
--- that, each (non-floating) window showing `bufnr` is first switched to a
--- neighbouring listed buffer. Modified buffers are never closed.
---@param bufnr? integer  Defaults to the current buffer (nil / 0).
function M.close(bufnr)
	if not bufnr or bufnr == 0 then
		bufnr = vim.api.nvim_get_current_buf()
	end
	if not vim.api.nvim_buf_is_valid(bufnr) then
		return
	end

	if vim.bo[bufnr].modified then
		vim.notify("Unsaved buffer: " .. vim.fn.bufname(bufnr), vim.log.levels.WARN)
		return
	end

	-- Replacement: the next listed buffer, else the previous one.
	local bufs, idx = listed_buffers(), nil
	for i, b in ipairs(bufs) do
		if b == bufnr then
			idx = i
			break
		end
	end
	local replacement = idx and (bufs[idx + 1] or bufs[idx - 1])

	if replacement then
		for _, win in ipairs(vim.fn.win_findbuf(bufnr)) do
			if vim.api.nvim_win_get_config(win).relative == "" then -- skip floating windows
				pcall(vim.api.nvim_win_set_buf, win, replacement)
			end
		end
	end

	local ok, err = pcall(vim.cmd, "bdelete " .. bufnr)
	if not ok then
		-- Report the real reason (e.g. a running terminal job), not a guess.
		vim.notify(tostring(err), vim.log.levels.WARN)
	end
end

-- ─────────────────────────────────────────────────────────────────────────────
-- Click handling
-- ─────────────────────────────────────────────────────────────────────────────

---@param bufnr integer
---@param button string  "l" | "m" | "r"
function M.click_tab(bufnr, button)
	if button == "l" then
		M.switch(bufnr)
	elseif button == "m" then
		M.close(bufnr)
	end
end

---@param bufnr integer
---@param button string
function M.click_close(bufnr, button)
	if button == "l" then
		M.close(bufnr)
	end
end

--- The single global entry point used by the tabline's %@...@ regions.
--- Signature is fixed by Neovim: (minwid, clicks, button, modifiers).
--- `minwid` is the click id: bufnr * 2 (tab) or bufnr * 2 + 1 (close button).
---@param id integer
---@param button string
function _G.UiBufferlineClick(id, _, button)
	local bufnr, kind = math.floor(id / 2), id % 2
	if kind == 0 then
		M.click_tab(bufnr, button)
	else
		M.click_close(bufnr, button)
	end
end

-- ─────────────────────────────────────────────────────────────────────────────
-- Labels
-- ─────────────────────────────────────────────────────────────────────────────

--- Split a buffer path into segments (URI scheme and trailing slashes removed).
---@param path string
---@return string[]
local function path_segments(path)
	path = path:gsub("^%w+://", ""):gsub("/+$", "")
	local segs = {}
	for seg in path:gmatch("[^/]+") do
		segs[#segs + 1] = seg
	end
	return segs
end

--- Escape `%` so the tabline does not interpret file names as format codes.
---@param s string
---@return string
local function escape(s)
	return (s:gsub("%%", "%%%%"))
end

--- Build unique labels: start with the basename and keep prepending parent
--- directories to the entries that still collide, until all are unique.
---@param bufs integer[]
---@return string[]
local function build_labels(bufs)
	local segs, depth, labels = {}, {}, {}
	for i, b in ipairs(bufs) do
		segs[i] = path_segments(vim.api.nvim_buf_get_name(b))
		depth[i] = 1
	end

	local function label(i)
		local s = segs[i]
		if #s == 0 then
			return "[No Name]"
		end
		return table.concat(s, "/", math.max(1, #s - depth[i] + 1), #s)
	end

	for _ = 1, 20 do -- hard cap, in case two buffers share an identical path
		local count = {}
		for i = 1, #bufs do
			labels[i] = label(i)
			count[labels[i]] = (count[labels[i]] or 0) + 1
		end
		local changed = false
		for i = 1, #bufs do
			if count[labels[i]] > 1 and depth[i] < #segs[i] then
				depth[i] = depth[i] + 1
				changed = true
			end
		end
		if not changed then
			break
		end
	end

	for i = 1, #bufs do
		labels[i] = label(i)
	end
	return labels
end

-- ─────────────────────────────────────────────────────────────────────────────
-- Viewport (sticky scrolling)
-- ─────────────────────────────────────────────────────────────────────────────

--- Last tab index that fits when starting at `first`. Always includes `first`.
local function fit_right(widths, first, total)
	local used, last = 0, first - 1
	for i = first, #widths do
		if i > first and used + widths[i] > total then
			break
		end
		used = used + widths[i]
		last = i
	end
	return last
end

--- First tab index that fits when ending at `last`. Always includes `last`.
local function fit_left(widths, last, total)
	local used, first = 0, last + 1
	for i = last, 1, -1 do
		if i < last and used + widths[i] > total then
			break
		end
		used = used + widths[i]
		first = i
	end
	return first
end

--- Choose the visible range [first, last].
--- The previous `first` is kept unless the anchor tab has left the view, so the
--- tabs do not jump around while you switch buffers.
---@param widths integer[]
---@param anchor integer  Index of the current buffer's tab
---@param available integer  Columns available for tabs
---@return integer first, integer last
local function compute_view(widths, anchor, available)
	local n, sum = #widths, 0
	for _, w in ipairs(widths) do
		sum = sum + w
	end
	if sum <= available then
		state.first = 1
		return 1, n
	end

	local avail = available - INDICATOR_COLS
	local first = math.min(math.max(state.first, 1), n)
	local last = fit_right(widths, first, avail)

	if anchor < first then
		first = anchor
		last = fit_right(widths, first, avail)
	elseif anchor > last then
		last = anchor
		first = fit_left(widths, last, avail)
		last = fit_right(widths, first, avail)
	end

	if last == n then -- use up trailing slack by pulling earlier tabs into view
		first = fit_left(widths, n, avail)
	end

	state.first = first
	return first, last
end

-- ─────────────────────────────────────────────────────────────────────────────
-- Rendering
-- ─────────────────────────────────────────────────────────────────────────────

---@return string
local function render_impl()
	local bufs = listed_buffers()
	if #bufs == 0 then
		return ""
	end

	-- Resolve the anchor by buffer number, so it survives index shifts and
	-- non-listed current buffers (help, quickfix, ...).
	local cur_buf = vim.api.nvim_get_current_buf()
	for _, b in ipairs(bufs) do
		if b == cur_buf then
			state.anchor_buf = b
		end
	end
	local anchor
	for i, b in ipairs(bufs) do
		if b == state.anchor_buf then
			anchor = i
		end
	end
	anchor = anchor or math.min(math.max(state.first, 1), #bufs)

	local labels = build_labels(bufs)
	local items, widths = {}, {}
	local close_w = vim.fn.strdisplaywidth(config.close_icon)

	for i, b in ipairs(bufs) do
		local modified = vim.bo[b].modified and (" " .. config.modified_icon) or ""
		local text = " " .. labels[i] .. modified .. " "
		local hl = (b == cur_buf) and "%#BufLineActive#" or "%#BufLineInactive#"

		items[i] = table.concat({
			hl,
			("%%%d@v:lua.UiBufferlineClick@%s%%X"):format(b * 2, escape(text)),
			("%%%d@v:lua.UiBufferlineClick@%s %%X"):format(b * 2 + 1, config.close_icon),
		})
		-- label + close icon + its trailing space + separator space
		widths[i] = vim.fn.strdisplaywidth(text) + close_w + 1 + 1
	end

	-- Right-aligned tabpage indicator (only when there are several tabpages).
	local ntabs = vim.fn.tabpagenr("$")
	local tab_text = ntabs > 1 and (" %d/%d "):format(vim.fn.tabpagenr(), ntabs) or ""

	local first, last = compute_view(widths, anchor, vim.o.columns - vim.fn.strdisplaywidth(tab_text))

	local out = {}
	if first > 1 then
		out[#out + 1] = "%#BufLineFill# ‹ "
	end
	for i = first, last do
		out[#out + 1] = items[i] .. "%#BufLineFill# "
	end
	if last < #bufs then
		out[#out + 1] = "%#BufLineFill#› "
	end
	out[#out + 1] = "%#BufLineFill#%="
	if tab_text ~= "" then
		out[#out + 1] = "%#BufLineTab#" .. tab_text
	end
	return table.concat(out) .. "%#BufLineFill#"
end

--- Build the tabline string.
--- Used as: vim.o.tabline = "%!v:lua.require'ui.bufferline'.render()"
--- Wrapped in pcall: if the expression of 'tabline' errors, Neovim disables the
--- option; here an error degrades to an empty tabline and is reported once.
---@return string
function M.render()
	local ok, result = pcall(render_impl)
	if ok then
		return result
	end
	if not state.error_reported then
		state.error_reported = true
		vim.schedule(function()
			vim.notify("ui.bufferline render error: " .. tostring(result), vim.log.levels.ERROR)
		end)
	end
	return "%#BufLineFill#"
end

-- ─────────────────────────────────────────────────────────────────────────────
-- Setup
-- ─────────────────────────────────────────────────────────────────────────────

---@param opts? BufferlineOpts
function M.setup(opts)
	config = vim.tbl_deep_extend("force", defaults, opts or {})
	state.error_reported = false

	apply_highlights()

	local group = vim.api.nvim_create_augroup("ui_bufferline", { clear = true })

	vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = apply_highlights })

	-- Repaint the modified marker immediately when 'modified' flips.
	vim.api.nvim_create_autocmd("BufModifiedSet", {
		group = group,
		callback = function()
			vim.cmd.redrawtabline()
		end,
	})

	if config.hide_when_single then
		local function update_visibility()
			local show = #listed_buffers() > 1 or vim.fn.tabpagenr("$") > 1
			local want = show and 2 or 0
			if vim.o.showtabline ~= want then -- write only on change (avoids redundant redraws)
				vim.o.showtabline = want
			end
		end
		vim.api.nvim_create_autocmd(
			{ "VimEnter", "BufAdd", "BufDelete", "BufWipeout", "BufEnter", "TabNew", "TabClosed" },
			{
				group = group,
				callback = function()
					vim.schedule(update_visibility)
				end,
			}
		)
	else
		vim.o.showtabline = 2
	end

	vim.o.tabline = "%!v:lua.require'ui.bufferline'.render()"
end

return M
