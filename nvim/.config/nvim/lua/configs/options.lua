-- ==========================================
-- UI
-- ==========================================

vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.cursorline = true
vim.opt.wrap = false
vim.opt.scrolloff = 8
vim.opt.sidescrolloff = 8

vim.opt.signcolumn = "yes"
vim.opt.cmdheight = 1
vim.opt.showmode = false
vim.opt.shortmess:append("sI")

vim.opt.list = true
vim.opt.listchars = {
	tab = "  ",
	trail = "·",
	extends = "»",
	precedes = "«",
	nbsp = "░",
}


-- ==========================================
-- Editing
-- ==========================================

vim.opt.tabstop = 4
vim.opt.softtabstop = 4
vim.opt.shiftwidth = 4
vim.opt.expandtab = false

vim.opt.autoindent = true
vim.opt.smartindent = true
vim.opt.showmatch = true

vim.opt.backspace = { "start", "eol", "indent" }


-- ==========================================
-- Files
-- ==========================================

vim.opt.swapfile = false
vim.opt.backup = false
vim.opt.undofile = true


-- ==========================================
-- Behavior
-- ==========================================

vim.opt.mouse = "a"
vim.opt.clipboard:append("unnamedplus")


-- ==========================================
-- Diagnostic
-- ==========================================

vim.diagnostic.config({
	virtual_text = {
		spacing = 4,
		prefix = "●",
		severity = {
			min = vim.diagnostic.severity.ERROR,
			max = vim.diagnostic.severity.ERROR,
		},
	},
	signs = false,
	underline = true,
	update_in_insert = false,
	severity_sort = true,
	float = {
		border = "solid",
		source = "if_many",
		header = "",
		max_width = 100,
		max_height = 20,
	},
})
