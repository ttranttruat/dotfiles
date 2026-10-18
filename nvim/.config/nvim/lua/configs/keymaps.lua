vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- NORMAL
vim.keymap.set("n", "<leader>w", "<cmd>write<CR>")
vim.keymap.set("n", "<leader>q", "<cmd>quit<CR>")
vim.keymap.set("n", "\\\\", "<cmd>Explore<CR>")

-- VISUAL
vim.keymap.set("v", "<", "<gv", {
	noremap = true,
	silent = true,
	desc = "Decrease line indentation"
})
vim.keymap.set("v", ">", ">gv", {
	noremap = true,
	silent = true,
	desc = "Increase line indentation"
})
