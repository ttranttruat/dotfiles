local util = require("config.util")

local M = {}

local TIMEOUT_MS = 3000

-- clang-format's fallback style (LLVM) indents with 2 spaces: projects without a
-- .clang-format need a ~/.clang-format with UseTab: Always, IndentWidth: 4, TabWidth: 4.
local function clang_format(file)
	return { "clang-format", "--assume-filename=" .. file, "--fallback-style=LLVM" }
end

-- Format on save only runs for the filetypes listed here.
local formatters = {
	lua = function(file)
		return { "stylua", "--search-parent-directories", "--stdin-filepath", file, "-" }
	end,
	c = clang_format,
	cpp = clang_format,
}

-- Replace only the lines that differ, so marks, folds and the cursor are kept.
-- Hunks are applied bottom-up so earlier line numbers stay valid.
local function apply(buf, old, new)
	local hunks = vim.text.diff(
		table.concat(old, "\n") .. "\n",
		table.concat(new, "\n") .. "\n",
		{ result_type = "indices" }
	)

	for i = #hunks, 1, -1 do
		local start_a, count_a, start_b, count_b = unpack(hunks[i])
		-- count_a == 0 is a pure insertion: start_a is the line BEFORE it
		local first = count_a > 0 and start_a - 1 or start_a
		local lines = vim.list_slice(new, start_b, start_b + count_b - 1)
		vim.api.nvim_buf_set_lines(buf, first, first + count_a, false, lines)
	end
end

---@param buf? integer
function M.format(buf)
	buf = buf or vim.api.nvim_get_current_buf()
	local build = formatters[vim.bo[buf].filetype]

	if build then
		local cmd = build(vim.api.nvim_buf_get_name(buf))

		if vim.fn.executable(cmd[1]) == 1 then
			local old = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
			local res = vim.system(cmd, { stdin = table.concat(old, "\n") .. "\n", text = true }):wait(TIMEOUT_MS)

			if res.code ~= 0 then
				local msg = vim.trim(res.stderr or "")
				if msg == "" then
					msg = "exit code " .. res.code
				end
				vim.notify(cmd[1] .. ": " .. msg, vim.log.levels.ERROR)
				return
			end

			-- empty output with exit code 0 means a broken formatter: never wipe the buffer
			if res.stdout == "" then
				return
			end

			local new = vim.split(res.stdout, "\n", { plain = true })
			if new[#new] == "" then
				table.remove(new)
			end

			if not vim.deep_equal(old, new) then
				apply(buf, old, new)
			end
			return
		end

		-- the LSP fallback may format in a different style
		vim.notify_once(cmd[1] .. " not found, falling back to LSP formatting", vim.log.levels.WARN)
	end

	vim.lsp.buf.format({ bufnr = buf, timeout_ms = TIMEOUT_MS })
end

vim.api.nvim_create_autocmd("BufWritePre", {
	group = util.augroup("format_on_save"),
	desc = "Format on save",
	callback = function(ev) -- must not return true (that would delete the autocmd)
		if formatters[vim.bo[ev.buf].filetype] then
			M.format(ev.buf)
		end
	end,
})

return M
