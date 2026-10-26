-- Click on the name: switch buffer
function _G.BufSwitchClick(bufnr, _, button)
	if button == "l" then
		vim.api.nvim_set_current_buf(bufnr)
	end
end

-- Click ✕: close buffer (unsaved buffers will not be closed)
function _G.BufCloseClick(bufnr, _, button)
	if button ~= "l" then return end
	local ok, err = pcall(vim.cmd, "bdelete " .. bufnr)
	if not ok then
		vim.notify("Unsaved buffer: " .. tostring(err), vim.log.levels.WARN)
	end
end

-- Extract only the filename; remove the full path
local function buf_label(b)
	local name = b.name or ""
	name = name:gsub("^%w+://", "")     -- remove scheme: term://, oil://, ...
	name = name:gsub("/+$", "")         -- remove trailing slash (netrw directory)
	name = name:match("([^/]+)$") or "" -- extract only the filename
	if name == "" then name = "[No Name]" end
	return name
end

-- Set up tabline
function _G.BufferLine()
	local cur = vim.api.nvim_get_current_buf()
	local parts = {}
	for _, b in ipairs(vim.fn.getbufinfo({ buflisted = 1 })) do
		local hl = (b.bufnr == cur) and "%#BufLineActive#" or "%#BufLineInactive#"
		local mod = b.changed == 1 and " ●" or ""

		parts[#parts + 1] = table.concat({
			hl,
			"%", b.bufnr, "@v:lua.BufSwitchClick@ ", buf_label(b), mod, " %X",
			"%", b.bufnr, "@v:lua.BufCloseClick@✕ %X",
		})
	end
	return table.concat(parts, "%#BufLineFill# ") .. "%#BufLineFill#"
end

vim.o.tabline = "%!v:lua.BufferLine()"

-- Color based on a colorscheme (links to existing highlight groups)
local function set_hl()
	vim.api.nvim_set_hl(0, "BufLineActive", { link = "PmenuSel" })
	vim.api.nvim_set_hl(0, "BufLineInactive", { link = "StatusLineNC" })
	vim.api.nvim_set_hl(0, "BufLineFill", { link = "Normal" })
end
set_hl()
vim.api.nvim_create_autocmd("ColorScheme", { callback = set_hl })

-- Automatically hide when there is only <= 1 buffer
local function update_visibility()
	local n = #vim.fn.getbufinfo({ buflisted = 1 })
	vim.o.showtabline = n > 1 and 2 or 0
end

vim.api.nvim_create_autocmd(
	{ "VimEnter", "BufAdd", "BufDelete", "BufWipeout", "BufEnter" },
	{ callback = function() vim.schedule(update_visibility) end }
)

-- Buffer keymaps
vim.keymap.set("n", "<Tab>", "<cmd>bnext<cr>", { desc = "Next Buffer" })
vim.keymap.set("n", "<S-Tab>", "<cmd>bprevious<cr>", { desc = "Prev Buffer" })
vim.keymap.set("n", "<leader>x", "<cmd>bdelete<cr>", { desc = "Close buffer" })
