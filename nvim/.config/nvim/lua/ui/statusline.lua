local M = {}

-- Keep statusline backgrounds transparent; derive foregrounds from the active colorscheme.
local palette = {
	StlModeNormal = { "DiagnosticOk", "String" },
	StlModeInsert = { "DiagnosticInfo", "Function" },
	StlModeVisual = { "DiagnosticError", "Error" },
	StlModeReplace = { "DiagnosticWarn", "WarningMsg" },
	StlModeCommand = { "DiagnosticHint", "Special" },
	StlModeSelect = { "DiagnosticHint", "Special" },
	StlModeTerminal = { "DiagnosticOk", "String" },
	StlModeUnknown = { "Comment" },
	StlText = { "Normal", "StatusLine" },
	StlMuted = { "Comment", "Normal" },
	StlAccent = { "Function", "Identifier", "Normal" },
	StlAdded = { "GitSignsAdd", "Added", "diffAdded" },
	StlChanged = { "GitSignsChange", "Changed", "diffChanged" },
	StlRemoved = { "GitSignsDelete", "Removed", "diffRemoved" },
	StlError = { "DiagnosticError", "ErrorMsg" },
	StlWarn = { "DiagnosticWarn", "WarningMsg" },
	StlInfo = { "DiagnosticInfo", "Normal" },
	StlHint = { "DiagnosticHint", "Special" },
}

local mode_info = {
	n = { "●", "Normal" },
	i = { "●", "Insert" },
	v = { "●", "Visual" },
	V = { "●", "Visual" },
	["\22"] = { "●", "Visual" },
	s = { "●", "Select" },
	S = { "●", "Select" },
	["\19"] = { "●", "Select" },
	R = { "●", "Replace" },
	c = { "●", "Command" },
	t = { "●", "Terminal" },
}

local function fg_from(groups)
	for _, group in ipairs(groups) do
		local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = group, link = false })
		if ok and hl.fg then
			return hl.fg
		end
	end
end

local function apply_highlights()
	local fallback = fg_from({ "Normal" })	
	for name, groups in pairs(palette) do
		vim.api.nvim_set_hl(0, name, {
			fg = fg_from(groups) or fallback,
			bg = "NONE",
			bold = name:match("^StlMode") ~= nil,
		})
	end
end

local function escape_statusline(text)
	return (text:gsub("%%", "%%%%"))
end

local function highlighted(group, text)
	return ("%%#%s#%s%%#StlText#"):format(group, text)
end

local function separator()
	return highlighted("StlMuted", " │ ")
end

local function mode_component()
	local info = mode_info[vim.api.nvim_get_mode().mode:sub(1, 1)]
	if not info then
		return highlighted("StlModeUnknown", "●")
	end
	return highlighted("StlMode" .. info[2], info[1])
end

local function file_size(buf)
	local name = vim.api.nvim_buf_get_name(buf)
	if name == "" then
		return ""
	end

	local size = vim.fn.getfsize(name)
	if size < 0 then
		return ""
	end

	local value, unit = size, "b"
	if size >= 1024 * 1024 then
		value, unit = size / (1024 * 1024), "m"
	elseif size >= 1024 then
		value, unit = size / 1024, "k"
	end
	return highlighted("StlMuted", ("%.1f%s"):format(value, unit))
end

local function filename_component(buf)
	local name = vim.api.nvim_buf_get_name(buf):gsub("^%w+://", "")
	name = name:match("([^/]+)$") or "[No Name]"

	local flags = ""
	if vim.bo[buf].modified then
		flags = flags .. " [+]"
	end
	if vim.bo[buf].readonly or not vim.bo[buf].modifiable then
		flags = flags .. " [RO]"
	end
	return highlighted("StlAccent", escape_statusline(name .. flags))
end

local function diagnostics_component(buf)
	local counts = vim.diagnostic.count(buf)
	local severity = vim.diagnostic.severity
	local parts = {}
	for _, item in ipairs({
		{ severity.ERROR, "StlError", "×" },
		{ severity.WARN, "StlWarn", "▲" },
		{ severity.INFO, "StlInfo", "●" },
		{ severity.HINT, "StlHint", "◆" },
	}) do
		local count = counts[item[1]] or 0
		if count > 0 then
			parts[#parts + 1] = highlighted(item[2], ("%s %d"):format(item[3], count))
		end
	end
	return table.concat(parts, " ")
end

local function location_component(winid, buf)
	local line = vim.api.nvim_win_get_cursor(winid)[1]
	local total = math.max(vim.api.nvim_buf_line_count(buf), 1)
	local column = vim.fn.virtcol({ line, "$" }, winid)
	local percent = math.floor((line / total) * 100)
	return highlighted("StlMuted", ("%d:%d  %d%%"):format(line, column, percent))
end

local function lsp_component(buf)
	local clients = vim.lsp.get_clients({ bufnr = buf })
	if #clients == 0 then
		return ""
	end
	table.sort(clients, function(a, b)
		return a.name < b.name
	end)
	return highlighted("StlInfo", "⚙ LSP: " .. escape_statusline(clients[1].name))
end

local function fileformat_component(buf)
	local encoding = vim.bo[buf].fileencoding
	if encoding == "" then
		encoding = vim.o.encoding
	end
	return highlighted("StlMuted", encoding:upper() .. "  " .. vim.bo[buf].fileformat:upper())
end

local function git_component(buf)
	local status = vim.b[buf].gitsigns_status_dict
	if not status then
		return ""
	end

	local parts = {}
	if status.head and status.head ~= "" then
		parts[#parts + 1] = highlighted("StlAccent", "♬ " .. escape_statusline(status.head))
	end
	for _, item in ipairs({
		{ status.added, "StlAdded", "+" },
		{ status.changed, "StlChanged", "~" },
		{ status.removed, "StlRemoved", "-" },
	}) do
		if (item[1] or 0) > 0 then
			parts[#parts + 1] = highlighted(item[2], item[3] .. " " .. item[1])
		end
	end
	return table.concat(parts, " ")
end

local function join_group(items)
	return table.concat(vim.tbl_filter(function(item)
		return item ~= nil and item ~= ""
	end, items), separator())
end

local function render_impl()
	local winid = vim.g.statusline_winid or vim.api.nvim_get_current_win()
	local buf = vim.api.nvim_win_get_buf(winid)
	local location = location_component(winid, buf)

	if winid ~= vim.api.nvim_get_current_win() then
		return table.concat({ "%#StlMuted#", filename_component(buf), "%=", location, " " })
	end

	-- Keep related values together: filename and diagnostics; branch and working-tree diff.
	local file_group = join_group({ filename_component(buf), diagnostics_component(buf) })
	local left = join_group({ mode_component(), file_size(buf), file_group, location, lsp_component(buf) })
	local right = join_group({ fileformat_component(buf), git_component(buf) })
	return table.concat({ "%<", left, "%=", right, " " })
end

M.render = function()
	local ok, result = pcall(render_impl)
	if ok then
		return result
	end
	if not M.reported_error then
		M.reported_error = true
		vim.schedule(function()
			vim.notify("ui.statusline render error: " .. tostring(result), vim.log.levels.ERROR)
		end)
	end
	return "%#StlText# %f%=%l:%c "
end

function M.setup()
	apply_highlights()

	local group = vim.api.nvim_create_augroup("user_statusline", { clear = true })
	vim.api.nvim_create_autocmd("ColorScheme", {
		group = group,
		desc = "Refresh statusline colors from the active colorscheme",
		callback = apply_highlights,
	})

	local function redraw()
		pcall(vim.cmd, "redrawstatus")
	end
	vim.api.nvim_create_autocmd({ "ModeChanged", "CmdlineEnter", "CmdlineLeave", "DiagnosticChanged", "LspAttach", "LspDetach" }, {
		group = group,
		callback = redraw,
	})
	vim.api.nvim_create_autocmd("User", {
		group = group,
		pattern = "GitSignsUpdate",
		callback = redraw,
	})

	vim.o.statusline = "%!v:lua.require'ui.statusline'.render()"
end

return M
