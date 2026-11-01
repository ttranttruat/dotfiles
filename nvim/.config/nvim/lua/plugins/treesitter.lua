--- lua/plugins/treesitter.lua
---
--- Syntax highlighting and indentation through tree-sitter (nvim-treesitter,
--- `main` branch: a rewrite that no longer has the old `configs.setup` API).
---
--- Requires on PATH: `tree-sitter` CLI, a C compiler, `tar` and `curl`
--- (parsers are compiled locally). See :checkhealth nvim-treesitter.
---
--- Indentation: this replaces the legacy 'smartindent' that options.lua
--- intentionally leaves off. Languages without an indents query keep plain
--- 'autoindent' behaviour.
---
--- First run: parsers install asynchronously, so the very first buffer opened
--- has no highlighting until it is reopened.

-- ─────────────────────────────────────────────────────────────────────────────
-- Keep parsers in sync with the plugin
-- ─────────────────────────────────────────────────────────────────────────────

-- Rebuild the parsers after the plugin is installed or updated. Registered BEFORE
-- vim.pack.add, so the very first install is covered too (see lua/config/pack.lua).
local pack = require("config.pack")
pack.hooks["nvim-treesitter"] = function()
	vim.cmd("TSUpdate")
end

vim.pack.add({
	{ src = "https://github.com/nvim-treesitter/nvim-treesitter", version = "main" },
})

-- ─────────────────────────────────────────────────────────────────────────────
-- Parsers
-- ─────────────────────────────────────────────────────────────────────────────

-- Neovim bundles c, lua, vim, vimdoc and markdown parsers, but nvim-treesitter's
-- queries must match the parser version, so install all of them from here.
-- Already-installed parsers are skipped.
require("nvim-treesitter").install({
	"vim", "vimdoc",
	"markdown", "markdown_inline", -- markdown injects markdown_inline: both are required
	"lua", "c", "cpp",
})

-- ─────────────────────────────────────────────────────────────────────────────
-- Enable per buffer
-- ─────────────────────────────────────────────────────────────────────────────

vim.api.nvim_create_autocmd("FileType", {
	group = vim.api.nvim_create_augroup("user_treesitter_start", { clear = true }),
	callback = function(ev)
		-- fails (silently) for filetypes without an installed parser: oil, help-less buffers, ...
		if pcall(vim.treesitter.start, ev.buf) then
			vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
		end
	end,
})
