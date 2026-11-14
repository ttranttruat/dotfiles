local util = require("config.util")

local M = {}

-- Foreground and attributes of the colorscheme are kept; only the background goes.
local groups = {
	"StatusLine",
	"StatusLineNC",
	"NormalFloat",
	"FloatBorder",
	"FloatTitle",
	"FloatFooter",
	"Pmenu",
	"BlinkCmpMenu",
	"BlinkCmpMenuBorder",
	"BlinkCmpDoc",
	"BlinkCmpDocBorder",
	"BlinkCmpDocSeparator",
	"BlinkCmpSignatureHelp",
	"BlinkCmpSignatureHelpBorder",
}

local function apply()
	for _, name in ipairs(groups) do
		local hl = vim.api.nvim_get_hl(0, { name = name, link = false })
		if next(hl) ~= nil then
			hl.bg = nil
			hl.ctermbg = nil
			hl.reverse = false -- the statusline groups use reverse video
			vim.api.nvim_set_hl(0, name, hl)
		end
	end
end

function M.setup()
	apply()

	vim.api.nvim_create_autocmd("ColorScheme", {
		group = util.augroup("transparent"),
		desc = "Re-apply transparent backgrounds",
		callback = function()
			apply()
			vim.schedule(apply) -- again after other ColorScheme autocmds that may restore a background
		end,
	})
end

return M
