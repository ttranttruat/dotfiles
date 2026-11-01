--- lua/config/autocmds.lua
---
--- Minimal general-purpose behaviours that do not depend on any plugin:
---
---   1. highlight_yank   Flash the yanked text for a moment.
---   2. auto_nohlsearch  Hide search highlights as soon as you move on.
---
--- Autocmds that belong to a plugin or to LSP live next to that plugin
--- (lua/plugins/*.lua, or the LspAttach autocmd).
---
--- Conventions
---   * Every autocmd has a `desc` and belongs to an augroup created with
---     `clear = true`, so re-sourcing this file never duplicates autocmds.
---   * Requires Neovim 0.12+ (same as lua/config/pack.lua), so `vim.hl` is used
---     directly, without a fallback to the deprecated `vim.highlight`.

-- ─────────────────────────────────────────────────────────────────────────────
-- Highlight yanked text
-- ─────────────────────────────────────────────────────────────────────────────

vim.api.nvim_create_autocmd("TextYankPost", {
	group = vim.api.nvim_create_augroup("user_highlight_yank", { clear = true }),
	desc = "Highlight yanked text",
	callback = function()
		vim.hl.on_yank({ timeout = 150 })
	end,
})

-- ─────────────────────────────────────────────────────────────────────────────
-- Automatic :nohlsearch
-- ─────────────────────────────────────────────────────────────────────────────

-- Search highlights stay visible right after a search and disappear on the next
-- unrelated key press in Normal mode.
--
-- How it works: `:nohlsearch` only hides the highlight (v:hlsearch = 0); Vim
-- turns it back on by itself whenever a search runs (`/`, `?`, `n`, `N`, `*`,
-- `#`, `g*`, `gn`...). So we never have to "re-show" anything: we only hide the
-- highlight on keys that do not start a search.
--
-- Why not a CursorMoved autocmd: a search moves the cursor itself, so the
-- highlight would be cleared right after every `n` or `/foo<CR>`.
--
-- Why the `keep` set: `n`, `N`, `/`, `?`, `*` and `#` must not hide the
-- highlight, because they are about to search. As a bonus, when such a key is
-- only the argument of another command (`fn`, `tn`, `rn`, `"n`...) nothing is
-- searched, so the worst case is a highlight that stays visible, never one that
-- reappears by mistake.
--
-- Limits: searches started from the command line (`:s`, `:g`) hide the
-- highlight until the next `n`/`N`. The hide is scheduled so it runs after the
-- key has been handled.
--
-- `vim.on_key` keeps one callback per namespace, so re-sourcing is safe.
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
