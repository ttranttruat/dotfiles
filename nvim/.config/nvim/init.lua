-- ========== Options ==========
vim.g.mapleader = " "
vim.g.maplocalleader = " "

vim.opt.number = true
vim.opt.cursorline = true
vim.opt.wrap = false
vim.opt.scrolloff = 8
vim.opt.sidescrolloff = 8

vim.opt.splitright = true
vim.opt.splitbelow = true

vim.opt.signcolumn = "yes"

vim.opt.shortmess:append("sI")

vim.opt.tabstop = 4
vim.opt.softtabstop = 4
vim.opt.shiftwidth = 4
vim.opt.expandtab = false

vim.opt.autoindent = true
vim.opt.smartindent = true
vim.opt.showmatch = true

vim.opt.backspace = { "start", "eol", "indent" }

vim.opt.swapfile = false
vim.opt.backup = false
vim.opt.undofile = true

vim.opt.mouse = "a"
vim.opt.clipboard:append("unnamedplus")

-- ========== Keymaps ==========
vim.keymap.set("n", "<leader>w", "<cmd>write<CR>")
vim.keymap.set("n", "<leader>q", "<cmd>quit<CR>")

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
vim.keymap.set("x", "<C-j>", ":<C-u>execute \"'<,'>move '>+\" . v:count1<cr>gv=gv", {
	desc = "Move selection down",
})
vim.keymap.set("x", "<C-k>", ":<C-u>execute \"'<,'>move '<-\" . (v:count1 + 1)<cr>gv=gv", {
	desc = "Move selection up",
})

-- ========== Configs ==========
require("treesitter")
require("colorscheme")
require("bufferline")
require("statusline")
require("explorer")
require("lsp")
require("cmp")
require("git")
