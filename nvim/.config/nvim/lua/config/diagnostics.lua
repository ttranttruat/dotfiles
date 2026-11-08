--- lua/config/diagnostics.lua
---
--- Diagnostic display and keymaps. Built into Neovim: no plugin, and it works
--- for any diagnostic source (LSP, linters), so it is not tied to lsp.lua.
---
--- Load order: any.

-- ─────────────────────────────────────────────────────────────────────────────
-- Display
-- ─────────────────────────────────────────────────────────────────────────────

vim.diagnostic.config({
	virtual_text = { prefix = "●" }, -- inline message at the end of the line
	severity_sort = true,            -- errors above warnings in lists and on the same line
	update_in_insert = false,        -- do not refresh while typing (default)
	float = { border = "rounded", source = true }, -- always name the source (clangd, clang-tidy, ...)
	signs = {
		text = {
			[vim.diagnostic.severity.ERROR] = "●",
			[vim.diagnostic.severity.WARN] = "●",
			[vim.diagnostic.severity.INFO] = "●",
			[vim.diagnostic.severity.HINT] = "●",
		},
	},
})

-- ─────────────────────────────────────────────────────────────────────────────
-- Keymaps
-- ─────────────────────────────────────────────────────────────────────────────

vim.keymap.set("n", "<leader>d", vim.diagnostic.open_float, { desc = "Line diagnostics" })
vim.keymap.set("n", "[d", function() vim.diagnostic.jump({ count = -1 }) end, { desc = "Prev diagnostic" })
vim.keymap.set("n", "]d", function() vim.diagnostic.jump({ count = 1 }) end, { desc = "Next diagnostic" })
