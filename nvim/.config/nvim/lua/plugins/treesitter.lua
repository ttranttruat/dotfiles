require("config.pack").hooks["nvim-treesitter"] = function()
	vim.cmd("TSUpdate")
end

vim.pack.add({
	{ src = "https://github.com/nvim-treesitter/nvim-treesitter", version = "main" },
})

require("nvim-treesitter").install({
	"vim",
	"vimdoc",
	"markdown",
	"markdown_inline",
	"lua",
	"c",
	"cpp",
})

vim.api.nvim_create_autocmd("FileType", {
	group = require("config.util").augroup("treesitter_start"),
	callback = function(ev)
		if pcall(vim.treesitter.start, ev.buf) then
			vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
		end
	end,
})
