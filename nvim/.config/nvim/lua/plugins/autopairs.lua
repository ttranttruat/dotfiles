--- lua/plugins/autopairs.lua
---
--- Auto-close brackets and quotes: nvim-autopairs.
---
--- Treesitter check (check_ts): whether to add a closing character is decided
--- from the syntax tree, not only from the neighbouring characters. It uses
--- Neovim's built-in vim.treesitter (the plugin no longer depends on
--- nvim-treesitter) and needs the parser of the language, see
--- lua/plugins/treesitter.lua.
---
--- Insert-mode keys mapped by the plugin (buffer-local, plugin defaults):
---   <CR>  between a pair, put the closing character on its own line
---   <BS>  on an opening character, delete the closing one too
--- blink.cmp maps <CR> as well ("accept", then "fallback"). After changing either
--- plugin check both: `(<CR>` expands the pair, and <CR> accepts a selected
--- completion item. See the README troubleshooting table if one stops working.
---
--- Load order: any; placed after plugins.cmp by convention (editing helpers).

vim.pack.add({ "https://github.com/windwp/nvim-autopairs" })

require("nvim-autopairs").setup({
	check_ts = true, -- decide from the syntax tree (plugin default: false)

	-- Per language: treesitter node types in which NO pair is added.
	-- Only languages with a parser installed here matter. Add an entry when you
	-- add a language (`false` turns the treesitter check off for it).
	ts_config = {
		lua = { "string" }, -- no pairs inside Lua strings
	},

	-- Filetypes where the plugin stays off (this replaces the plugin's default list).
	disable_filetype = { "oil" }, -- oil buffers hold file names, not code
})
