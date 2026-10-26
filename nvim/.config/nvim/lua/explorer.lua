vim.pack.add({ "https://github.com/stevearc/oil.nvim" })

require("oil").setup({
	default_file_explorer = true,
	skip_confirm_for_simple_edits = true,
	view_options = {
		show_hidden = true,
		is_always_hidden = function(name, _)
			return name == ".." or name == ".git"
		end,
	},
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
		padding = 2,
		max_width = 0.7,
		max_height = 0.7,
		border = "rounded",
	},
})

vim.keymap.set("n", "\\\\", "<cmd>Oil<cr>")
vim.keymap.set("n", "<leader>e",
	function()
		require("oil").toggle_float()
	end,
	{ desc = "Oil (floating)" }
)

vim.api.nvim_create_user_command("PackUpdate", function()
	vim.pack.update()
end, { desc = "Cập nhật tất cả plugin" })
