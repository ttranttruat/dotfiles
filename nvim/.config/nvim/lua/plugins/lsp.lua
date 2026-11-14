local util = require("config.util")

vim.pack.add({
	"https://github.com/neovim/nvim-lspconfig",
	"https://github.com/mason-org/mason.nvim",
	"https://github.com/mason-org/mason-lspconfig.nvim",
})

local servers = { "lua_ls", "clangd" }

require("mason").setup()
require("mason-lspconfig").setup({
	ensure_installed = servers,
	automatic_enable = false,
})

vim.lsp.enable(servers)

vim.api.nvim_create_autocmd("LspAttach", {
	group = util.augroup("lsp_attach"),
	callback = function(ev)
		local map = util.buf_map(ev.buf)

		map("n", "gd", vim.lsp.buf.definition, "Go to definition")
		map("n", "gD", vim.lsp.buf.declaration, "Go to declaration")
		map("n", "gy", vim.lsp.buf.type_definition, "Go to type definition")

		local client = vim.lsp.get_client_by_id(ev.data.client_id)
		if client and client.name == "clangd" then
			map("n", "<leader>h", function()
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
