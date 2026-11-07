--- lua/ui/statusline.lua
---
--- A native, dependency-free, transparent statusline for Neovim (0.10+).
--- Replacement for a lualine setup with no icons and a transparent background.
---
--- Layout
---   <Mode>  <filename [+]/[RO]>  <+added ~changed -removed>   ...   <● warn ● error ● info>  <line:col>
---
--- Features
---   * Fully transparent background (StatusLine / StatusLineNC bg cleared).
---   * No colour is declared here. Every colour is read from highlight groups
---     of the ACTIVE COLORSCHEME (see "Colours" below), so the statusline
---     follows whatever theme you load and changes with `:colorscheme`.
---   * Git diff counts from gitsigns.nvim or mini.diff if present (optional);
---     the component is hidden when neither is available.
---   * Diagnostics from vim.diagnostic (no plugin needed).
---   * The file name is truncated first (`%<`) when the window is too narrow,
---     so the right-hand side (diagnostics, position) stays visible.
---   * Works with `laststatus = 3` (global) and per-window statuslines.
---   * Error-proof: render() is wrapped in pcall, so a bug can never make
---     Neovim disable the 'statusline' option.
---   * Redraws on mode changes, command-line enter/leave, diagnostics and
---     git-sign updates; colours are re-read on every `:colorscheme`.
---
--- Installation
---   Place this file at:  ~/.config/nvim/lua/ui/statusline.lua
---   Then, in init.lua:
---
---       require("ui.statusline").setup()
---
---   The colorscheme may be loaded before or after setup(): colours are
---   (re)computed whenever a colorscheme is applied.
---
--- Options (all optional)
---
---       require("ui.statusline").setup({
---         globalstatus = true,
---         set_options = true,       -- set laststatus / showmode for you
---         symbols = { modified = "[+]", readonly = "[RO]", unnamed = "[No Name]" },
---       })
---
--- Colours
---   Each statusline highlight group takes its foreground from the first group
---   of its chain (in `palette` below) that the colorscheme defines with a
---   foreground colour. The background is always transparent.
---   Mode labels use the diagnostic palette, which nearly every colorscheme
---   defines consistently: green (ok), blue (info), red (error), yellow (warn),
---   cyan (hint). To get different colours, change the colorscheme, or edit the
---   chains in `palette`.
---
--- Highlight groups created
---   StlMode<Kind>  (Normal, Insert, Visual, Replace, Command, Select, Terminal, Unknown)
---   StlText, StlTextNC, StlAdded, StlChanged, StlRemoved, StlWarn, StlError, StlInfo

local M = {}

-- ─────────────────────────────────────────────────────────────────────────────
-- Configuration
-- ─────────────────────────────────────────────────────────────────────────────

---@class StatuslineOpts
---@field globalstatus boolean
---@field set_options boolean
---@field symbols table<string, string>
local defaults = {
	globalstatus = true,
	set_options = true,

	symbols = {
		modified = "[+]",
		readonly = "[RO]",
		unnamed = "[No Name]",
		added = "+",
		changed = "~",
		removed = "-",
		diagnostic = "●",
	},
}

local config = vim.deepcopy(defaults)

--- Where each colour comes from: a chain of highlight groups of the active
--- colorscheme. The first group with a foreground colour wins; if none has one,
--- the foreground of `Normal` is used.
---@type table<string, string[]>
local palette = {
	-- Mode label, one entry per mode kind (see `mode_info`)
	StlModeNormal = { "DiagnosticOk", "String" },
	StlModeInsert = { "DiagnosticInfo", "Function" },
	StlModeVisual = { "DiagnosticError", "Error" },
	StlModeReplace = { "DiagnosticWarn", "WarningMsg" },
	StlModeCommand = { "DiagnosticHint", "Special" },
	StlModeSelect = { "DiagnosticHint", "Special" },
	StlModeTerminal = { "DiagnosticOk", "String" },
	StlModeUnknown = { "Comment" },

	-- Plain text
	StlText = { "StatusLine", "Normal" },
	StlTextNC = { "StatusLineNC", "Comment" },

	-- Git diff
	StlAdded = { "Added", "diffAdded", "GitSignsAdd" },
	StlChanged = { "Changed", "diffChanged", "GitSignsChange" },
	StlRemoved = { "Removed", "diffRemoved", "GitSignsDelete" },

	-- Diagnostics
	StlWarn = { "DiagnosticWarn", "WarningMsg" },
	StlError = { "DiagnosticError", "ErrorMsg" },
	StlInfo = { "DiagnosticInfo", "Normal" },
}

--- First character of `mode()` -> { label, colour kind }.
--- The colour kind selects the `StlMode<Kind>` group.
--- "\22" is CTRL-V (blockwise visual), "\19" is CTRL-S (blockwise select).
local mode_info = {
	n = { "Nor", "Normal" },
	i = { "Ins", "Insert" },
	v = { "Vis", "Visual" },
	V = { "Vis", "Visual" },
	["\22"] = { "Vis", "Visual" },
	s = { "Sel", "Select" },
	S = { "Sel", "Select" },
	["\19"] = { "Sel", "Select" },
	R = { "Rep", "Replace" },
	c = { "Cmd", "Command" },
	t = { "Ter", "Terminal" },
}
local unknown_mode = { "Unk", "Unknown" }

local error_reported = false

-- ─────────────────────────────────────────────────────────────────────────────
-- Highlights
-- ─────────────────────────────────────────────────────────────────────────────

--- Foreground colour of the first group in `groups` that has one, or nil.
--- Links are resolved, so groups that only link to another group work.
---@param groups string[]
---@return integer|nil
local function fg_from(groups)
	for _, group in ipairs(groups) do
		local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = group, link = false })
		if ok and hl.fg then
			return hl.fg
		end
	end
	return nil
end

--- Make StatusLine / StatusLineNC transparent (remove bg and reverse video).
local function clear_statusline_bg()
	for _, group in ipairs({ "StatusLine", "StatusLineNC" }) do
		local hl = vim.api.nvim_get_hl(0, { name = group, link = false })
		hl.bg = nil
		hl.reverse = false
		vim.api.nvim_set_hl(0, group, hl)
	end
end

--- (Re)define every highlight group from the current colorscheme (all bg = NONE).
local function apply_highlights()
	clear_statusline_bg()

	local fallback = fg_from({ "Normal" })

	for name, groups in pairs(palette) do
		vim.api.nvim_set_hl(0, name, {
			fg = fg_from(groups) or fallback,
			bg = "NONE",
			bold = name:find("^StlMode") ~= nil or nil, -- only the mode label is bold
		})
	end
end

-- ─────────────────────────────────────────────────────────────────────────────
-- Components
-- Each returns a statusline string, or "" to hide itself.
-- ─────────────────────────────────────────────────────────────────────────────

--- Escape `%` so file names are not interpreted as statusline format codes.
---@param s string
---@return string
local function escape(s)
	return (s:gsub("%%", "%%%%"))
end

---@return string
local function mode_component()
	local mode = vim.api.nvim_get_mode().mode
	local info = mode_info[mode:sub(1, 1)] or unknown_mode
	return ("%%#StlMode%s# %s "):format(info[2], info[1])
end

--- File name (basename only) plus [+] / [RO] flags.
---@param buf integer
---@return string
local function filename_component(buf)
	local path = vim.api.nvim_buf_get_name(buf)
	path = path:gsub("^%w+://", ""):gsub("/+$", "") -- strip scheme and trailing slashes
	local name = path:match("([^/]+)$") or ""
	if name == "" then
		name = config.symbols.unnamed
	end

	local flags = ""
	if vim.bo[buf].modified then
		flags = flags .. " " .. config.symbols.modified
	end
	if vim.bo[buf].readonly or not vim.bo[buf].modifiable then
		flags = flags .. " " .. config.symbols.readonly
	end

	return escape(name .. flags)
end

--- Git diff counts. Sources: gitsigns.nvim, then mini.diff (both optional).
---@param buf integer
---@return string
local function diff_component(buf)
	local added, changed, removed
	local gs = vim.b[buf].gitsigns_status_dict
	if gs then
		added, changed, removed = gs.added, gs.changed, gs.removed
	else
		local md = vim.b[buf].minidiff_summary
		if not md then
			return ""
		end
		added, changed, removed = md.add, md.change, md.delete
	end

	local s, parts = config.symbols, {}
	if (added or 0) > 0 then
		parts[#parts + 1] = ("%%#StlAdded#%s%d"):format(s.added, added)
	end
	if (changed or 0) > 0 then
		parts[#parts + 1] = ("%%#StlChanged#%s%d"):format(s.changed, changed)
	end
	if (removed or 0) > 0 then
		parts[#parts + 1] = ("%%#StlRemoved#%s%d"):format(s.removed, removed)
	end
	return table.concat(parts, " ")
end

--- Diagnostic counts (warn, error, info), shown only when > 0.
---@param buf integer
---@return string
local function diagnostics_component(buf)
	local counts = vim.diagnostic.count(buf)
	local sev = vim.diagnostic.severity
	local icon = config.symbols.diagnostic

	local parts = {}
	for _, item in ipairs({
		{ sev.WARN, "StlWarn" },
		{ sev.ERROR, "StlError" },
		{ sev.INFO, "StlInfo" },
	}) do
		local n = counts[item[1]]
		if n and n > 0 then
			parts[#parts + 1] = ("%%#%s#%s %d"):format(item[2], icon, n)
		end
	end
	return table.concat(parts, " ")
end

--- Join non-empty components with a single space.
---@param list string[]
---@return string
local function join(list)
	return table.concat(vim.tbl_filter(function(s)
		return s ~= ""
	end, list), " ")
end

-- ─────────────────────────────────────────────────────────────────────────────
-- Rendering
-- ─────────────────────────────────────────────────────────────────────────────

---@return string
local function render_impl()
	-- `statusline_winid` is the window currently being drawn (set by Neovim).
	local winid = vim.g.statusline_winid or vim.api.nvim_get_current_win()
	local buf = vim.api.nvim_win_get_buf(winid)
	local active = winid == vim.api.nvim_get_current_win()

	local location = "%3l:%-2v"

	if not active then
		-- Reduced layout for inactive windows (visible only when laststatus != 3).
		return table.concat({ "%#StlTextNC# %<", filename_component(buf), "%=", location, " " })
	end

	-- `%<` marks where text is cut first when the window is too narrow.
	local left = join({
		mode_component(),
		"%<%#StlText#" .. filename_component(buf),
		diff_component(buf),
	})
	local right = join({
		diagnostics_component(buf),
		"%#StlText#" .. location,
	})

	return table.concat({ left, "%#StlText#%=", right, " " })
end

--- Build the statusline string.
--- Used as: vim.o.statusline = "%!v:lua.require'ui.statusline'.render()"
--- Wrapped in pcall: if the expression of 'statusline' errors, Neovim disables
--- the option; here an error degrades to a minimal line and is reported once.
---@return string
function M.render()
	local ok, result = pcall(render_impl)
	if ok then
		return result
	end
	if not error_reported then
		error_reported = true
		vim.schedule(function()
			vim.notify("ui.statusline render error: " .. tostring(result), vim.log.levels.ERROR)
		end)
	end
	return "%#StlText# %f%=%l:%c "
end

-- ─────────────────────────────────────────────────────────────────────────────
-- Setup
-- ─────────────────────────────────────────────────────────────────────────────

---@param opts? StatuslineOpts
function M.setup(opts)
	config = vim.tbl_deep_extend("force", defaults, opts or {})
	error_reported = false

	apply_highlights()

	local group = vim.api.nvim_create_augroup("ui_statusline", { clear = true })

	-- Re-read the colours whenever a colorscheme is applied. A second, scheduled
	-- pass runs after any other ColorScheme autocmds, which could otherwise
	-- restore StatusLine's background.
	vim.api.nvim_create_autocmd("ColorScheme", {
		group = group,
		callback = function()
			apply_highlights()
			vim.schedule(apply_highlights)
		end,
	})

	-- Redraw on events that do not always trigger a statusline redraw by themselves.
	-- While the command line is active the screen is not redrawn automatically,
	-- so CmdlineEnter / CmdlineLeave are needed for the "Cmd" mode label.
	vim.api.nvim_create_autocmd({ "ModeChanged", "CmdlineEnter", "CmdlineLeave", "DiagnosticChanged" }, {
		group = group,
		callback = function()
			pcall(vim.cmd, "redrawstatus")
		end,
	})
	vim.api.nvim_create_autocmd("User", {
		group = group,
		pattern = { "GitSignsUpdate", "MiniDiffUpdated" }, -- harmless if the plugins are absent
		callback = function()
			pcall(vim.cmd, "redrawstatus")
		end,
	})

	if config.set_options then
		vim.o.laststatus = config.globalstatus and 3 or 2
		vim.o.showmode = false -- the mode is already shown in the statusline
	end
	vim.o.statusline = "%!v:lua.require'ui.statusline'.render()"
end

return M
