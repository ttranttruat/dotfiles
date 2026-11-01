--- lua/plugins/explorer.lua
---
--- File explorer: oil.nvim. A directory is edited like a normal buffer: rename
--- a line to rename the file, delete a line to delete it, then :w to apply.
---
--- Load order: any. oil replaces netrw as the default explorer, so opening a
--- directory (`nvim .`) lands in oil.
---
--- Keymaps in this file: `\\` (current dir) and <leader>e (floating window).
--- Inside an oil buffer, the keymaps below are buffer-local and SHADOW some
--- global ones: gt (next tab), gc (comment operator), gv (reselect visual).

vim.pack.add({ "https://github.com/stevearc/oil.nvim" })

require("oil").setup({
	default_file_explorer = true,        -- take over directory buffers from netrw
	skip_confirm_for_simple_edits = true, -- no confirmation prompt for a single create/rename/delete

	-- ───────────────────────────────────────────────────────────────────────
	-- Listing
	-- ───────────────────────────────────────────────────────────────────────

	view_options = {
		show_hidden = true, -- list dotfiles
		is_always_hidden = function(name, _)
			return name == ".." or name == ".git" -- never list the parent entry or the .git directory
		end,
	},

	-- ───────────────────────────────────────────────────────────────────────
	-- Keymaps (oil buffers only)
	-- ───────────────────────────────────────────────────────────────────────

	use_default_keymaps = false, -- only the keys below exist
	keymaps = {
		["g?"] = "actions.show_help",
		["<CR>"] = "actions.select",
		["gv"] = { "actions.select", opts = { vertical = true }, desc = "Open in vertical split" },
		["gh"] = { "actions.select", opts = { horizontal = true }, desc = "Open in horizontal split" },
		["gt"] = { "actions.select", opts = { tab = true }, desc = "Open in a new tab" },
		["gp"] = "actions.preview",       -- preview the file under the cursor
		["gc"] = "actions.close",
		["gr"] = "actions.refresh",
		["<BS>"] = "actions.parent",      -- go up one directory
		["g."] = "actions.toggle_hidden", -- toggle dotfiles (show_hidden only sets the initial state)
	},

	-- ───────────────────────────────────────────────────────────────────────
	-- Floating window (<leader>e)
	-- ───────────────────────────────────────────────────────────────────────

	float = {
		padding = 2,       -- space between the border and the content
		max_width = 0.7,   -- fraction of the editor width
		max_height = 0.7,  -- fraction of the editor height
		border = "rounded",
	},
})

-- ─────────────────────────────────────────────────────────────────────────────
-- Global keymaps
-- ─────────────────────────────────────────────────────────────────────────────

-- NOTE: "\\\\" in a Lua string is the two-key sequence \\ (backslash twice).
vim.keymap.set("n", "\\\\", "<cmd>Oil<cr>", { desc = "Oil (current dir)" })
vim.keymap.set("n", "<leader>e", function()
	require("oil").toggle_float()
end, { desc = "Oil (floating)" })
