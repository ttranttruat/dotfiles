--- lsp/lua_ls.lua
---
--- lua-language-server settings.
---
--- Neovim 0.11+ loads every lsp/<name>.lua on the runtimepath and merges them
--- (nvim-lspconfig's own lsp/lua_ls.lua first, this file on top), so this file
--- only lists what differs. The server is enabled in lua/plugins/lsp.lua.

---@type vim.lsp.Config
return {
	settings = {
		Lua = {
			runtime = { version = "LuaJIT" },      -- Neovim embeds LuaJIT
			diagnostics = { globals = { "vim" } }, -- do not warn about the `vim` global
			workspace = {
				checkThirdParty = false,           -- no "configure your environment?" prompt
				library = { vim.env.VIMRUNTIME },  -- Neovim's runtime files: completion/types for vim.*
			},
			telemetry = { enable = false },
		},
	},
}
