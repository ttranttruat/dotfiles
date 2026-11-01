--- lua/config/options.lua
---
--- Core editor options and leader keys.
---
--- Load order: require this file FIRST in init.lua. The leader keys must be set
--- before any mapping or plugin is loaded.

local opt = vim.opt

-- ─────────────────────────────────────────────────────────────────────────────
-- Leader keys
-- ─────────────────────────────────────────────────────────────────────────────

vim.g.mapleader = " "      -- prefix for user mappings (<leader>)
vim.g.maplocalleader = " " -- prefix for filetype-local mappings (<localleader>)

-- ─────────────────────────────────────────────────────────────────────────────
-- Appearance
-- ─────────────────────────────────────────────────────────────────────────────

opt.number = true         -- show absolute line numbers
opt.cursorline = true     -- highlight the line the cursor is on
opt.signcolumn = "yes:2"  -- always reserve 2 sign columns (diagnostic + git signs both fit)
opt.wrap = false          -- do not wrap long lines
opt.winborder = "rounded" -- rounded border on floating windows (hover, diagnostics, ...)

-- ─────────────────────────────────────────────────────────────────────────────
-- Scrolling
-- ─────────────────────────────────────────────────────────────────────────────

opt.scrolloff = 8     -- keep 8 lines visible above/below the cursor
opt.sidescrolloff = 8 -- keep 8 columns visible left/right of the cursor

-- ─────────────────────────────────────────────────────────────────────────────
-- Windows
-- ─────────────────────────────────────────────────────────────────────────────

opt.splitright = true -- vertical splits open to the right
opt.splitbelow = true -- horizontal splits open below

-- ─────────────────────────────────────────────────────────────────────────────
-- Search
-- ─────────────────────────────────────────────────────────────────────────────

opt.ignorecase = true -- searches ignore case...
opt.smartcase = true  -- ...unless the pattern contains an uppercase letter

-- ─────────────────────────────────────────────────────────────────────────────
-- Messages
-- ─────────────────────────────────────────────────────────────────────────────

-- s: do not show "search hit BOTTOM, continuing at TOP"
-- I: do not show the intro screen on startup
opt.shortmess:append("sI")

-- ─────────────────────────────────────────────────────────────────────────────
-- Indentation (real tabs, 4 columns wide)
-- ─────────────────────────────────────────────────────────────────────────────

opt.tabstop = 4       -- a <Tab> character is displayed 4 columns wide
opt.softtabstop = 4   -- <Tab>/<BS> in insert mode move by 4 columns
opt.shiftwidth = 4    -- >>, << and auto-indent use 4 columns
opt.expandtab = false -- insert real tab characters, not spaces

-- 'smartindent' is intentionally NOT set: it is a legacy C-like mode that drags
-- a line starting with "#" to column 0 in every filetype without an indent
-- script (toml, conf, ...). Filetype indent and treesitter indent replace it.
opt.autoindent = true -- copy indent from the current line (Neovim default)
opt.showmatch = true  -- briefly jump to the matching bracket when typing one

opt.backspace = { "start", "eol", "indent" } -- <BS> may delete anything in insert mode (Neovim default)

-- ─────────────────────────────────────────────────────────────────────────────
-- Files & history
-- ─────────────────────────────────────────────────────────────────────────────

opt.swapfile = false -- no .swp files (no crash recovery)
opt.backup = false   -- no backup~ files
opt.undofile = true  -- persistent undo (stored in stdpath("state")/undo)

-- ─────────────────────────────────────────────────────────────────────────────
-- Input & clipboard
-- ─────────────────────────────────────────────────────────────────────────────

opt.mouse = "a" -- enable the mouse in all modes (Neovim default is "nvi")

-- Yank/delete/paste use the system clipboard (the "+" register). Note that
-- every delete (x, dd, ...) then overwrites the clipboard too.
-- Needs a clipboard provider (wl-clipboard, xclip, xsel...); see :checkhealth provider.
opt.clipboard:append("unnamedplus")
