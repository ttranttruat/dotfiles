--- lua/plugins/lsp.lua
---
--- Language servers: install them (Mason), enable them, and set LSP keymaps.
---
--- Per-server settings live in lsp/<name>.lua (lsp/lua_ls.lua, lsp/clangd.lua).
--- Diagnostics: lua/config/diagnostics.lua. Formatting: lua/config/format.lua.
--- Completion capabilities: lua/plugins/cmp.lua.
---
--- Requires: Neovim 0.12+ (vim.pack, vim.lsp.config / vim.lsp.enable).
---
--- Defaults provided by Neovim 0.11+ once a server attaches (not remapped here):
---   K hover, grn rename, gra code action, grr references, gri implementation,
---   grt type definition, gO document symbols, <C-s> signature help (insert).

vim.pack.add({
	"https://github.com/neovim/nvim-lspconfig", -- supplies the base lsp/<name>.lua definitions
	"https://github.com/mason-org/mason.nvim",
	"https://github.com/mason-org/mason-lspconfig.nvim",
})

-- ─────────────────────────────────────────────────────────────────────────────
-- Servers
-- ─────────────────────────────────────────────────────────────────────────────

-- Single source of truth: installed by Mason AND enabled below.
local servers = { "lua_ls", "clangd" }

require("mason").setup()
require("mason-lspconfig").setup({
	ensure_installed = servers, -- installed asynchronously on first start
	automatic_enable = false,   -- enabled explicitly below, so the list above is the whole truth
})

-- On the very first start Mason is still installing, so opening a file may report
-- "cmd not executable"; reopen the file once the install has finished.
vim.lsp.enable(servers)

-- ─────────────────────────────────────────────────────────────────────────────
-- Keymaps on attach (buffer-local)
-- ─────────────────────────────────────────────────────────────────────────────

vim.api.nvim_create_autocmd("LspAttach", {
	group = vim.api.nvim_create_augroup("user_lsp_attach", { clear = true }),
	callback = function(ev)
		local function map(lhs, rhs, desc)
			vim.keymap.set("n", lhs, rhs, { buffer = ev.buf, desc = desc })
		end

		map("gd", vim.lsp.buf.definition, "Go to definition")
		map("gD", vim.lsp.buf.declaration, "Go to declaration")
		map("gy", vim.lsp.buf.type_definition, "Go to type definition")

		-- clangd only: jump between foo.c <-> foo.h (non-standard request)
		local client = vim.lsp.get_client_by_id(ev.data.client_id)
		if client and client.name == "clangd" then
			map("<leader>h", function()
				local params = { uri = vim.uri_from_bufnr(ev.buf) }
				client:request("textDocument/switchSourceHeader", params, function(err, result)
					if err or not result or result == "" then
						vim.notify("No matching source/header file found", vim.log.levels.WARN)
						return
					end
					vim.cmd("edit " .. vim.fn.fnameescape(vim.uri_to_fname(result)))
				end, ev.buf)
			end, "Switch source/header")
		end
	end,
})
