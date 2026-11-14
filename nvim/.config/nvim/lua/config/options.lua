local opt = vim.opt

vim.g.mapleader = " "
vim.g.maplocalleader = " "

opt.background = "dark"
opt.number = true
opt.cursorline = true
opt.signcolumn = "yes:2"

opt.winborder = "rounded"
opt.laststatus = 3
opt.showmode = false

opt.scrolloff = 8
opt.sidescrolloff = 8

opt.splitright = true
opt.splitbelow = true

opt.ignorecase = true
opt.smartcase = true

opt.shortmess:append("sI")

opt.tabstop = 4
opt.softtabstop = 4
opt.shiftwidth = 4

opt.showmatch = true

opt.swapfile = false
opt.undofile = true

opt.mouse = "a"
opt.clipboard:append("unnamedplus")
