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
---   * Mode label coloured per mode. Colours come from highlight groups of the
---     active colorscheme, from explicit hex values, or from a built-in preset
---     (`preset = "everforest"`).
---   * Git diff counts from gitsigns.nvim or mini.diff if present (optional);
---     the component is hidden when neither is available.
---   * Diagnostics from vim.diagnostic (no plugin needed).
---   * The file name is truncated first (`%<`) when the window is too narrow,
---     so the right-hand side (diagnostics, position) stays visible.
---   * Works with `laststatus = 3` (global) and per-window statuslines.
---   * Error-proof: render() is wrapped in pcall, so a bug can never make
---     Neovim disable the 'statusline' option.
---   * Redraws on mode changes, command-line enter/leave, diagnostics and
---     git-sign updates; highlights are re-applied on every `:colorscheme`.
---
--- Installation
---   Place this file at:  ~/.config/nvim/lua/ui/statusline.lua
---   Then, in init.lua (after the colorscheme has been loaded):
---
---       require("ui.statusline").setup({ preset = "everforest" })
---
--- Options (all optional)
---
---       require("ui.statusline").setup({
---         preset = "everforest",    -- or nil to derive colours from highlight groups
---         globalstatus = true,
---         set_options = true,       -- set laststatus / showmode for you
---         mode_colors = {           -- overrides; each value is one of:
---           Normal = "#a7c080",     --   a hex colour
---           Insert = "String",      --   a highlight group name (fg is used)
---           Visual = { "Error", "ErrorMsg" }, -- a list: first group with an fg wins
---         },
---         symbols = { modified = "[+]", readonly = "[RO]", unnamed = "[No Name]" },
---       })
---
--- Highlight groups created
---   StlMode<Kind>  (Normal, Insert, Visual, Replace, Command, Select, Terminal, Unknown)
---   StlText, StlTextNC, StlAdded, StlChanged, StlRemoved, StlWarn, StlError, StlInfo

local M = {}

-- ─────────────────────────────────────────────────────────────────────────────
-- Configuration
-- ─────────────────────────────────────────────────────────────────────────────

--- Built-in colour presets (approximate values of the everforest palette).
M.presets = {
	everforest = {
		Normal = "#a7c080",
		Insert = "#d3c6aa",
		Visual = "#e67e80",
		Replace = "#e69875",
		Command = "#dbbc7f",
		Select = "#d699b6",
		Terminal = "#83c092",
		Unknown = "#859289",
	},
}

---@class StatuslineOpts
---@field preset? string
---@field globalstatus boolean
---@field set_options boolean
---@field mode_colors table<string, string|string[]>
---@field symbols table<string, string>
local defaults = {
	preset = nil,
	globalstatus = true,
	set_options = true,

	-- Fallback chains of highlight groups: the first group that has a foreground wins.
	mode_colors = {
		Normal = { "DiagnosticOk", "String" },
		Insert = { "DiagnosticInfo", "Function" },
		Visual = { "DiagnosticError", "Error" },
		Replace = { "DiagnosticWarn", "WarningMsg" },
		Command = { "DiagnosticHint", "Special" },
		Select = { "DiagnosticHint", "Special" },
		Terminal = { "DiagnosticOk", "String" },
		Unknown = { "Comment" },
	},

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

--- First character of `mode()` -> { label, colour kind }.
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

--- Resolve a colour spec to an integer RGB value, or nil.
--- A spec is a number, a "#rrggbb" string, a highlight group name,
--- or a list of group names (first one with a foreground wins).
---@param spec number|string|string[]|nil
---@return integer|nil
local function resolve_color(spec)
	if type(spec) == "number" then
		return spec
	end
	if type(spec) == "string" then
		if spec:sub(1, 1) == "#" then
			return tonumber(spec:sub(2), 16)
		end
		spec = { spec }
	end
	for _, group in ipairs(spec or {}) do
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

--- Define every highlight group used by the statusline (all with bg = NONE).
local function apply_highlights()
	clear_statusline_bg()

	local fallback = resolve_color("Normal")

	local function define(name, spec, extra)
		local hl = vim.tbl_extend("force", { fg = resolve_color(spec) or fallback, bg = "NONE" }, extra or {})
		vim.api.nvim_set_hl(0, name, hl)
	end

	for kind, spec in pairs(config.mode_colors) do
		define("StlMode" .. kind, spec, { bold = true })
	end

	define("StlText", { "StatusLine", "Normal" })
	define("StlTextNC", { "StatusLineNC", "Comment" })

	define("StlAdded", { "Added", "diffAdded", "GitSignsAdd" })
	define("StlChanged", { "Changed", "diffChanged", "GitSignsChange" })
	define("StlRemoved", { "Removed", "diffRemoved", "GitSignsDelete" })

	define("StlWarn", { "DiagnosticWarn", "WarningMsg" })
	define("StlError", { "DiagnosticError", "ErrorMsg" })
	define("StlInfo", { "DiagnosticInfo", "Normal" })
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

--- Merge options. `mode_colors` is merged key by key (not deep-merged), because
--- its values may be lists, and list merging is not what we want here.
---@param opts? StatuslineOpts
local function build_config(opts)
	opts = opts or {}

	local rest = vim.tbl_extend("force", {}, opts)
	rest.mode_colors = nil
	local cfg = vim.tbl_deep_extend("force", defaults, rest)

	cfg.mode_colors = vim.deepcopy(defaults.mode_colors)
	local preset = opts.preset and M.presets[opts.preset]
	for _, source in ipairs({ preset or {}, opts.mode_colors or {} }) do
		for kind, spec in pairs(source) do
			cfg.mode_colors[kind] = spec
		end
	end
	return cfg
end

---@param opts? StatuslineOpts
function M.setup(opts)
	config = build_config(opts)
	error_reported = false

	apply_highlights()

	local group = vim.api.nvim_create_augroup("ui_statusline", { clear = true })

	-- Re-apply after the colorscheme changes. A second, scheduled pass runs after
	-- any other ColorScheme autocmds, which could otherwise restore StatusLine's bg.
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
	vim.api.nvim_create_autocmd(
		{ "ModeChanged", "CmdlineEnter", "CmdlineLeave", "DiagnosticChanged" },
		{
			group = group,
			callback = function()
				pcall(vim.cmd, "redrawstatus")
			end,
		}
	)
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
