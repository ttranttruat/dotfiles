vim.pack.add({ "https://github.com/lewis6991/gitsigns.nvim" })

local util = require("config.util")

-- Keymaps use <leader>g: <leader>h is the clangd source/header switch.
require("gitsigns").setup({
	on_attach = function(bufnr)
		local gs = require("gitsigns")
		local map = util.buf_map(bufnr)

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

		map("n", "<leader>gs", gs.stage_hunk, "Stage/unstage hunk")
		map("n", "<leader>gr", gs.reset_hunk, "Reset hunk")
		map("v", "<leader>gs", function()
			gs.stage_hunk({ vim.fn.line("."), vim.fn.line("v") })
		end, "Stage/unstage selected lines")
		map("v", "<leader>gr", function()
			gs.reset_hunk({ vim.fn.line("."), vim.fn.line("v") })
		end, "Reset selected lines")
		map("n", "<leader>gp", gs.preview_hunk, "Preview hunk")

		map("n", "<leader>gb", function()
			gs.blame_line({ full = true })
		end, "Blame line (full)")
		map("n", "<leader>gB", gs.toggle_current_line_blame, "Toggle inline blame")
	end,
})
