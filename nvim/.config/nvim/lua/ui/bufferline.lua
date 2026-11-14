local util = require("config.util")
local symbols = require("config.symbols")

local M = {}

local state = {
	anchor_buf = nil, -- last listed current buffer: stable while special buffers are current
	first = 1, -- index of the first visible tab
}

-- Columns used by the overflow indicators: " ‹ " (3) + "› " (2).
local INDICATOR_COLS = 5

-- `default = true` lets a colorscheme define these groups itself and win.
local function apply_highlights()
	local set = vim.api.nvim_set_hl
	set(0, "BufLineActive", { link = "PmenuSel", default = true })
	set(0, "BufLineInactive", { link = "StatusLineNC", default = true })
	set(0, "BufLineFill", { link = "Normal", default = true })
	set(0, "BufLineTab", { link = "TabLineSel", default = true })
end

---@return integer[]
local function listed_buffers()
	return vim.tbl_filter(function(b)
		return vim.api.nvim_buf_is_valid(b) and vim.bo[b].buflisted
	end, vim.api.nvim_list_bufs())
end

-- A plain `:bdelete` also closes every other window showing the buffer, so each
-- non-floating window showing it is first switched to a neighbouring listed
-- buffer. Modified buffers are never closed.
---@param bufnr? integer  Defaults to the current buffer.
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
			if vim.api.nvim_win_get_config(win).relative == "" then
				pcall(vim.api.nvim_win_set_buf, win, replacement)
			end
		end
	end

	local ok, err = pcall(vim.cmd, "bdelete " .. bufnr)
	if not ok then
		vim.notify(tostring(err), vim.log.levels.WARN)
	end
end

-- Global because the tabline %@func@ click syntax only reliably takes plain
-- global function names. Signature fixed by Neovim: (minwid, clicks, button, modifiers).
-- `id` is bufnr * 2 for the tab and bufnr * 2 + 1 for its close button.
function _G.UiBufferlineClick(id, _, button)
	local bufnr, on_close_button = math.floor(id / 2), id % 2 == 1

	if on_close_button then
		if button == "l" then
			M.close(bufnr)
		end
	elseif button == "l" then
		if vim.api.nvim_buf_is_valid(bufnr) then
			vim.api.nvim_set_current_buf(bufnr)
		end
	elseif button == "m" then
		M.close(bufnr)
	end
end

local function path_segments(path)
	local segs = {}
	for seg in util.strip_scheme(path):gmatch("[^/]+") do
		segs[#segs + 1] = seg
	end
	return segs
end

-- Start with the basename and keep prepending parent directories to the
-- entries that still collide, until all labels are unique.
local function build_labels(bufs)
	local segs, depth, labels = {}, {}, {}
	for i, b in ipairs(bufs) do
		segs[i] = path_segments(vim.api.nvim_buf_get_name(b))
		depth[i] = 1
	end

	local function label(i)
		local s = segs[i]
		if #s == 0 then
			return symbols.unnamed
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

-- Last tab index that fits when starting at `first` (always includes `first`).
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

-- First tab index that fits when ending at `last` (always includes `last`).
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

-- The previous `first` is kept until the anchor tab leaves the view, so tabs do
-- not jump around while switching buffers.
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

local function render_impl()
	local bufs = listed_buffers()
	if #bufs == 0 then
		return ""
	end

	local cur_buf = vim.api.nvim_get_current_buf()
	if vim.tbl_contains(bufs, cur_buf) then
		state.anchor_buf = cur_buf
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
	local close_w = vim.fn.strdisplaywidth(symbols.close)

	for i, b in ipairs(bufs) do
		local modified = vim.bo[b].modified and (" " .. symbols.dot) or ""
		local text = " " .. labels[i] .. modified .. " "
		local hl = (b == cur_buf) and "%#BufLineActive#" or "%#BufLineInactive#"

		items[i] = table.concat({
			hl,
			("%%%d@v:lua.UiBufferlineClick@%s%%X"):format(b * 2, util.escape(text)),
			("%%%d@v:lua.UiBufferlineClick@%s %%X"):format(b * 2 + 1, symbols.close),
		})
		-- label + close icon + its trailing space + separator space
		widths[i] = vim.fn.strdisplaywidth(text) + close_w + 1 + 1
	end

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

M.render = util.safe_render("ui.bufferline", render_impl, "%#BufLineFill#")

function M.setup()
	apply_highlights()

	local group = util.augroup("bufferline")

	vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = apply_highlights })

	vim.api.nvim_create_autocmd("BufModifiedSet", {
		group = group,
		callback = function()
			vim.cmd.redrawtabline()
		end,
	})

	-- hide the tabline with a single listed buffer and a single tabpage
	local function update_visibility()
		local want = (#listed_buffers() > 1 or vim.fn.tabpagenr("$") > 1) and 2 or 0
		if vim.o.showtabline ~= want then -- write only on change: avoids redundant redraws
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

	vim.o.tabline = "%!v:lua.require'ui.bufferline'.render()"
end

return M
