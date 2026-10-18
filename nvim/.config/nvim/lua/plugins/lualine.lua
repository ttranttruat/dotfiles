vim.pack.add({ "https://github.com/nvim-lualine/lualine.nvim" })

local function transparent_everforest()
	package.loaded["lualine.themes.everforest"] = nil
	local theme = vim.deepcopy(require("lualine.themes.everforest"))
	for _, sections in pairs(theme) do
		for name, c in pairs(sections) do
			if name == "a" then
				sections[name] = { fg = c.bg or c.fg, bg = "NONE", gui = "bold" }
			else
				sections[name] = { fg = c.fg, bg = "NONE" }
			end
		end
	end
	return theme
end

local mode_names = {
	n       = "Nor",
	i       = "Ins",
	v       = "Vis",
	V       = "Vis",
	["\22"] = "Vis",
	s       = "Sel",
	S       = "Sel",
	R       = "Rep",
	c       = "Cmd",
	t       = "Ter",
}

local visual_modes = { v = true, V = true, ["\22"] = true }

local function clear_statusline_bg()
	for _, group in ipairs({ "StatusLine", "StatusLineNC" }) do
		local hl = vim.api.nvim_get_hl(0, { name = group, link = false })
		hl.bg = nil
		hl.reverse = false
		vim.api.nvim_set_hl(0, group, hl)
	end
end

local function setup_lualine()
	clear_statusline_bg()

	require("lualine").setup({
		options = {
			theme = transparent_everforest(),
			globalstatus = true,
			icons_enabled = false,
			component_separators = "",
			section_separators = "",
		},
		sections = {
			lualine_a = {
				function() return mode_names[vim.fn.mode()] or "Unk" end,
			},
			lualine_b = {},
			lualine_c = {
				{
					"filename",
					path = 0,
					symbols = { modified = "[+]", readonly = "[RO]", unnamed = "[No Name]" },
				},
				{
					"diff",
					symbols = { added = "+", modified = "~", removed = "-" },
					diff_color = {
						added    = { fg = "#a7c080" },
						modified = { fg = "#7fbbb3" },
						removed  = { fg = "#e67e80" },
					},
				},
			},
			lualine_x = {	
				{
					"diagnostics",
					sources = { "nvim_diagnostic" },
					sections = { "warn", "error", "info" },
					symbols = { warn = "● ", error = "● ", info = "● " },
					colored = true,
				},
			},
			lualine_y = {},
			lualine_z = { "location" },
		},
		inactive_sections = {
			lualine_c = { "filename" },
			lualine_x = { "location" },
		},
	})
end

setup_lualine()

vim.api.nvim_create_autocmd("ColorScheme", {
	group = vim.api.nvim_create_augroup("LualineTransparent", { clear = true }),
	callback = setup_lualine,
})
