vim.pack.add({ "https://github.com/stevearc/oil.nvim" })

local map = require("config.util").map

require("oil").setup({
	skip_confirm_for_simple_edits = true,

	view_options = {
		show_hidden = true,
		is_always_hidden = function(name)
			return name == ".." or name == ".git"
		end,
	},

	-- Buffer-local: gv, gt and gc shadow the global gv, gt and the gc operator.
	use_default_keymaps = false,
	keymaps = {
		["g?"] = "actions.show_help",
		["<CR>"] = "actions.select",
		["gv"] = { "actions.select", opts = { vertical = true }, desc = "Open in vertical split" },
		["gh"] = { "actions.select", opts = { horizontal = true }, desc = "Open in horizontal split" },
		["gt"] = { "actions.select", opts = { tab = true }, desc = "Open in a new tab" },
		["gp"] = "actions.preview",
		["gc"] = "actions.close",
		["gr"] = "actions.refresh",
		["<BS>"] = "actions.parent",
		["g."] = "actions.toggle_hidden",
	},

	float = {
		max_width = 0.7,
		max_height = 0.7,
		border = "rounded",
	},
})

map("n", "\\\\", "<cmd>Oil<cr>", "Oil (current dir)")
map("n", "<leader>e", function()
	require("oil").toggle_float()
end, "Oil (floating)")
