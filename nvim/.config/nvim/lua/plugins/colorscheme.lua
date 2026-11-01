--- lua/plugins/colorscheme.lua
---
--- Colorscheme: everforest (dark, hard contrast, transparent background).
---
--- Load order: right after options.lua and BEFORE any plugin that defines its
--- own highlight groups. Everforest reads its g:everforest_* variables when
--- :colorscheme runs, so they must be set first.

vim.pack.add({ "https://github.com/sainnhe/everforest" })

-- ─────────────────────────────────────────────────────────────────────────────
-- Variant
-- ─────────────────────────────────────────────────────────────────────────────

vim.opt.background = "dark"           -- pinned: otherwise Neovim may auto-detect "light" from the terminal
vim.g.everforest_background = "hard"  -- contrast: "hard" | "medium" | "soft"

-- ─────────────────────────────────────────────────────────────────────────────
-- Style
-- ─────────────────────────────────────────────────────────────────────────────

vim.g.everforest_transparent_background = 1    -- 0 = opaque, 1 = transparent (see :help everforest for 2)
vim.g.everforest_enable_italic = 1             -- italic for keywords, types, ...
vim.g.everforest_disable_italic_comment = 1    -- ...but keep comments upright

-- ─────────────────────────────────────────────────────────────────────────────
-- Apply
-- ─────────────────────────────────────────────────────────────────────────────

vim.cmd.colorscheme("everforest")
