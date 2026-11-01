--- lua/plugins/git.lua
---
--- Git integration: gitsigns.nvim (signs in the sign column, hunk actions, blame).
---
--- Only deviations from the plugin defaults are written here; everything else
--- keeps the plugin default.
---
--- Keymaps use the <leader>g prefix (not <leader>h): <leader>h is already the
--- clangd source/header switch (lua/plugins/lsp.lua) and would make both wait on timeoutlen.
---
--- Sign column: options.lua reserves two columns (signcolumn = "yes:2"). With a
--- single column, diagnostic signs (priority 10) would hide git signs
--- (priority 6) on every line that has a diagnostic.

vim.pack.add({ "https://github.com/lewis6991/gitsigns.nvim" })

require("gitsigns").setup({
	-- Runs for every buffer gitsigns attaches to (inside a git repo).
	on_attach = function(bufnr)
		local gs = require("gitsigns")

		local function map(mode, lhs, rhs, desc)
			vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = desc })
		end

		-- ── Navigation ──────────────────────────────────────────────────────
		-- In diff mode keep the built-in ]c / [c (jump between diff changes).
		map("n", "]c", function()
			if vim.wo.diff then
				vim.cmd.normal({ "]c", bang = true })
			else
				gs.nav_hunk("next")
			end
		end, "Next hunk")

		map("n", "[c", function()
			if vim.wo.diff then
				vim.cmd.normal({ "[c", bang = true })
			else
				gs.nav_hunk("prev")
			end
		end, "Prev hunk")

		-- ── Hunk actions ────────────────────────────────────────────────────
		map("n", "<leader>gs", gs.stage_hunk, "Stage/unstage hunk")
		map("n", "<leader>gr", gs.reset_hunk, "Reset hunk")
		map("v", "<leader>gs", function()
			gs.stage_hunk({ vim.fn.line("."), vim.fn.line("v") })
		end, "Stage/unstage selected lines")
		map("v", "<leader>gr", function()
			gs.reset_hunk({ vim.fn.line("."), vim.fn.line("v") })
		end, "Reset selected lines")
		map("n", "<leader>gp", gs.preview_hunk, "Preview hunk")

		-- ── Blame ───────────────────────────────────────────────────────────
		map("n", "<leader>gb", function()
			gs.blame_line({ full = true })
		end, "Blame line (full)")
		map("n", "<leader>gB", gs.toggle_current_line_blame, "Toggle inline blame")
	end,
})
