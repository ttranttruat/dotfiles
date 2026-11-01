--- lua/config/format.lua
---
--- Format the buffer (<leader>f) and format on save.
---
--- External formatters run through stdin/stdout (no temp file). The result is
--- applied as a minimal diff, so marks, folds and the cursor stay where they
--- are (replacing the whole buffer would reset them). When a filetype has no
--- external formatter, or the executable is missing, it falls back to the
--- LSP formatter (vim.lsp.buf.format).
---
--- Requires on PATH: `stylua` (Lua), `clang-format` (C/C++).
--- Mason's lspconfig bridge does not install these; use `:Mason` or your
--- package manager.
---
--- Indentation: options.lua uses real tabs, 4 columns. stylua defaults to the
--- same. clang-format with the fallback style (LLVM) uses 2 SPACES, so put a
--- ~/.clang-format with `UseTab: Always`, `IndentWidth: 4`, `TabWidth: 4` for
--- projects that have no .clang-format of their own.
---
--- Load order: any (only needs vim.lsp for the fallback).

local TIMEOUT_MS = 3000 -- max time to wait for a formatter before giving up

-- ─────────────────────────────────────────────────────────────────────────────
-- Formatters: filetype -> function(filename) returning the command to run
-- ─────────────────────────────────────────────────────────────────────────────

local function clang_format(file)
	return { "clang-format", "--assume-filename=" .. file, "--fallback-style=LLVM" }
end

local formatters = {
	lua = function(file)
		return { "stylua", "--search-parent-directories", "--stdin-filepath", file, "-" }
	end,
	c = clang_format,
	cpp = clang_format,
}

-- ─────────────────────────────────────────────────────────────────────────────
-- Applying the result
-- ─────────────────────────────────────────────────────────────────────────────

-- vim.diff was renamed vim.text.diff in Neovim 0.12
local diff = vim.text and vim.text.diff or vim.diff

--- Replace only the lines that differ between `old` and `new` (lists of lines).
--- Hunks are applied bottom-up so earlier line numbers stay valid.
local function apply(buf, old, new)
	local hunks = diff(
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

-- ─────────────────────────────────────────────────────────────────────────────
-- Format
-- ─────────────────────────────────────────────────────────────────────────────

local function format(buf)
	buf = buf or vim.api.nvim_get_current_buf()
	local build = formatters[vim.bo[buf].filetype]

	if build then
		local cmd = build(vim.api.nvim_buf_get_name(buf))

		if vim.fn.executable(cmd[1]) == 1 then
			local old = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
			local input = table.concat(old, "\n") .. "\n"
			local res = vim.system(cmd, { stdin = input, text = true }):wait(TIMEOUT_MS)

			if res.code ~= 0 then
				local msg = vim.trim(res.stderr or "")
				if msg == "" then msg = "exit code " .. res.code end -- stderr is "" (not nil) when empty
				vim.notify(cmd[1] .. ": " .. msg, vim.log.levels.ERROR)
				return
			end

			-- an empty output with exit code 0 means a broken formatter: never wipe the buffer
			if res.stdout == "" then return end

			local new = vim.split(res.stdout, "\n", { plain = true })
			if new[#new] == "" then table.remove(new) end -- drop the empty item after the final newline

			if not vim.deep_equal(old, new) then apply(buf, old, new) end
			return
		end

		-- Missing tool: the fallback below may format in a DIFFERENT style, so say so (once).
		vim.notify_once(cmd[1] .. " not found, falling back to LSP formatting", vim.log.levels.WARN)
	end

	vim.lsp.buf.format({ bufnr = buf, timeout_ms = TIMEOUT_MS })
end

-- ─────────────────────────────────────────────────────────────────────────────
-- Keymap & format on save
-- ─────────────────────────────────────────────────────────────────────────────

vim.keymap.set("n", "<leader>f", function() format() end, { desc = "Format buffer" })

vim.api.nvim_create_autocmd("BufWritePre", {
	group = vim.api.nvim_create_augroup("user_format_on_save", { clear = true }),
	pattern = { "*.lua", "*.c", "*.h", "*.cpp", "*.hpp", "*.cc" },
	callback = function(ev) format(ev.buf) end, -- must not return true (that would delete the autocmd)
})
