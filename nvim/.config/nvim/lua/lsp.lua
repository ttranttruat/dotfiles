vim.pack.add({
	"https://github.com/neovim/nvim-lspconfig",
	"https://github.com/mason-org/mason.nvim",
	"https://github.com/mason-org/mason-lspconfig.nvim",
})

require("mason").setup()
require("mason-lspconfig").setup({
	ensure_installed = { "lua_ls", "clangd" },
})

-- ========== Lua ==========
vim.lsp.config("lua_ls", {
	settings = {
		Lua = {
			runtime = { version = "LuaJIT" },
			diagnostics = { globals = { "vim" } },
			workspace = {
				checkThirdParty = false,
				library = { vim.env.VIMRUNTIME },
			},
			telemetry = { enable = false },
		},
	},
})

-- ========== C/C++ ==========
vim.lsp.config("clangd", {
	cmd = {
		"clangd",
		"--background-index",
		"--clang-tidy",
		"--header-insertion=iwyu",
		"--completion-style=detailed",
		"--function-arg-placeholders=false",
	},
})

-- ========== Diagnostics ==========
vim.diagnostic.config({
	virtual_text = { prefix = "●" },
	severity_sort = true,
	update_in_insert = false,
	float = { border = "rounded", source = true },
	signs = {
		text = {
			[vim.diagnostic.severity.ERROR] = "E",
			[vim.diagnostic.severity.WARN] = "W",
			[vim.diagnostic.severity.INFO] = "I",
			[vim.diagnostic.severity.HINT] = "H",
		},
	},
})

-- ========== Keymap khi LSP attach ==========
vim.api.nvim_create_autocmd("LspAttach", {
	group = vim.api.nvim_create_augroup("UserLspAttach", { clear = true }),
	callback = function(ev)
		local function map(lhs, rhs, desc)
			vim.keymap.set("n", lhs, rhs, { buffer = ev.buf, desc = desc })
		end

		map("gd", vim.lsp.buf.definition, "Go to definition")
		map("gD", vim.lsp.buf.declaration, "Go to declaration")
		map("gy", vim.lsp.buf.type_definition, "Go to type definition")
		map("<leader>d", vim.diagnostic.open_float, "Line diagnostics")
		map("[d", function() vim.diagnostic.jump({ count = -1 }) end, "Prev diagnostic")
		map("]d", function() vim.diagnostic.jump({ count = 1 }) end, "Next diagnostic")

		local client = vim.lsp.get_client_by_id(ev.data.client_id)
		if client and client.name == "clangd" then
			map("<leader>h", function()
				local params = { uri = vim.uri_from_bufnr(ev.buf) }
				client:request("textDocument/switchSourceHeader", params, function(err, result)
					if err or not result then
						vim.notify("Không tìm thấy file tương ứng", vim.log.levels.WARN)
						return
					end
					vim.cmd.edit(vim.uri_to_fname(result))
				end, ev.buf)
			end, "Switch source/header")
		end
	end,
})

local formatters = {
	lua = function(f)
		return { "stylua", "--search-parent-directories", "--stdin-filepath", f, "-" }
	end,
	c = function(f)
		return { "clang-format", "--assume-filename=" .. f, "--fallback-style=LLVM" }
	end,
	cpp = function(f)
		return { "clang-format", "--assume-filename=" .. f, "--fallback-style=LLVM" }
	end,
}

local function format(buf)
	buf = buf or vim.api.nvim_get_current_buf()
	local build = formatters[vim.bo[buf].filetype]

	if build then
		local cmd = build(vim.api.nvim_buf_get_name(buf))
		if vim.fn.executable(cmd[1]) == 1 then
			local old = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
			local input = table.concat(old, "\n") .. "\n"
			local res = vim.system(cmd, { stdin = input, text = true }):wait(3000)

			if res.code ~= 0 then
				vim.notify(cmd[1] .. ": " .. (res.stderr or "error"), vim.log.levels.ERROR)
				return
			end

			local new = vim.split(res.stdout, "\n", { plain = true })
			if new[#new] == "" then table.remove(new) end

			if not vim.deep_equal(old, new) then
				local view = vim.fn.winsaveview()
				vim.api.nvim_buf_set_lines(buf, 0, -1, false, new)
				vim.fn.winrestview(view)
			end
			return
		end
	end

	vim.lsp.buf.format({ bufnr = buf })
end

vim.keymap.set("n", "<leader>f", function() format() end, { desc = "Format buffer" })

vim.api.nvim_create_autocmd("BufWritePre", {
	group = vim.api.nvim_create_augroup("UserFormatOnSave", { clear = true }),
	pattern = { "*.lua", "*.c", "*.h", "*.cpp", "*.hpp", "*.cc" },
	callback = function(ev) format(ev.buf) end,
})
