local util = require("config.util")
local symbols = require("config.symbols")

local M = {}

-- Each group takes its foreground from the first group of its chain that the
-- colorscheme defines with one (else `Normal`). Backgrounds: see ui/transparent.lua.
---@type table<string, string[]>
local palette = {
    StlModeNormal = { "DiagnosticOk", "String" },
    StlModeInsert = { "DiagnosticInfo", "Function" },
    StlModeVisual = { "DiagnosticError", "Error" },
    StlModeReplace = { "DiagnosticWarn", "WarningMsg" },
    StlModeCommand = { "DiagnosticHint", "Special" },
    StlModeSelect = { "DiagnosticHint", "Special" },
    StlModeTerminal = { "DiagnosticOk", "String" },
    StlModeUnknown = { "Comment" },

    StlText = { "StatusLine", "Normal" },
    StlTextNC = { "StatusLineNC", "Comment" },

    StlAdded = { "Added", "diffAdded", "GitSignsAdd" },
    StlChanged = { "Changed", "diffChanged", "GitSignsChange" },
    StlRemoved = { "Removed", "diffRemoved", "GitSignsDelete" },

    StlWarn = { "DiagnosticWarn", "WarningMsg" },
    StlError = { "DiagnosticError", "ErrorMsg" },
    StlInfo = { "DiagnosticInfo", "Normal" },
}

-- First character of mode() -> { label, StlMode<Kind> group }.
-- "\22" is CTRL-V (blockwise visual), "\19" is CTRL-S (blockwise select).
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

-- Links are resolved, so groups that only link to another group work.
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
            bold = name:find("^StlMode") ~= nil or nil,
        })
    end
end

local function mode_component()
    local info = mode_info[vim.api.nvim_get_mode().mode:sub(1, 1)] or unknown_mode
    return ("%%#StlMode%s# %s "):format(info[2], info[1])
end

local function filename_component(buf)
    local name = util.strip_scheme(vim.api.nvim_buf_get_name(buf)):match("([^/]+)$") or ""
    if name == "" then
        name = symbols.unnamed
    end

    local flags = ""
    if vim.bo[buf].modified then
        flags = flags .. " [+]"
    end
    if vim.bo[buf].readonly or not vim.bo[buf].modifiable then
        flags = flags .. " [RO]"
    end

    return util.escape(name .. flags)
end

local function diff_component(buf)
    local gs = vim.b[buf].gitsigns_status_dict
    if not gs then
        return ""
    end

    local parts = {}
    for _, item in ipairs({
        { gs.added,   "StlAdded",   "+" },
        { gs.changed, "StlChanged", "~" },
        { gs.removed, "StlRemoved", "-" },
    }) do
        if (item[1] or 0) > 0 then
            parts[#parts + 1] = ("%%#%s#%s%d"):format(item[2], item[3], item[1])
        end
    end
    return table.concat(parts, " ")
end

local function diagnostics_component(buf)
    local counts = vim.diagnostic.count(buf)
    local sev = vim.diagnostic.severity

    local parts = {}
    for _, item in ipairs({
        { sev.WARN,  "StlWarn" },
        { sev.ERROR, "StlError" },
        { sev.INFO,  "StlInfo" },
    }) do
        local n = counts[item[1]]
        if n and n > 0 then
            parts[#parts + 1] = ("%%#%s#%s %d"):format(item[2], symbols.dot, n)
        end
    end
    return table.concat(parts, " ")
end

local function join(list)
    return table.concat(
        vim.tbl_filter(function(s)
            return s ~= ""
        end, list),
        " "
    )
end

local function render_impl()
    local winid = vim.g.statusline_winid or vim.api.nvim_get_current_win()
    local buf = vim.api.nvim_win_get_buf(winid)
    local location = "%3l:%-2v"

    -- inactive windows are only visible when laststatus != 3
    if winid ~= vim.api.nvim_get_current_win() then
        return table.concat({ "%#StlTextNC# %<", filename_component(buf), "%=", location, " " })
    end

    -- `%<` marks where text is cut first when the window is too narrow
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

M.render = util.safe_render("ui.statusline", render_impl, "%#StlText# %f%=%l:%c ")

function M.setup()
    apply_highlights()

    local group = util.augroup("statusline")

    vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = apply_highlights })

    local function redraw()
        pcall(vim.cmd, "redrawstatus")
    end

    -- CmdlineEnter / CmdlineLeave: the screen is not redrawn while the command
    -- line is active, which the "Cmd" mode label needs.
    vim.api.nvim_create_autocmd({ "ModeChanged", "CmdlineEnter", "CmdlineLeave", "DiagnosticChanged" }, {
        group = group,
        callback = redraw,
    })
    vim.api.nvim_create_autocmd("User", { group = group, pattern = "GitSignsUpdate", callback = redraw })

    vim.o.statusline = "%!v:lua.require'ui.statusline'.render()"
end

return M
