local util = require("config.util")

vim.api.nvim_create_autocmd("TextYankPost", {
	group = util.augroup("highlight_yank"),
	desc = "Highlight yanked text",
	callback = function()
		vim.hl.on_yank({ timeout = 150 })
	end,
})

-- Hide the search highlight on the next key that does not start a search.
-- `:nohlsearch` only sets v:hlsearch = 0 and Vim turns it back on by itself when
-- a search runs, so nothing has to be re-shown. A CursorMoved autocmd would not
-- work: a search moves the cursor and would clear its own highlight.
-- Keys in `keep` are about to search; when one is only the argument of another
-- command (`fn`, `"n`...) the highlight merely stays visible.
local keep = { ["/"] = true, ["?"] = true, n = true, N = true, ["*"] = true, ["#"] = true }

vim.on_key(function(key)
	if vim.v.hlsearch == 0 or vim.fn.mode() ~= "n" or keep[vim.fn.keytrans(key)] then
		return
	end
	vim.schedule(function()
		if vim.v.hlsearch == 1 then
			vim.cmd.nohlsearch()
		end
	end)
end, vim.api.nvim_create_namespace("user_auto_nohlsearch"))
