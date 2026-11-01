--- init.lua
---
--- Entry point. Contains no settings: it only loads modules, in a fixed order.
---
--- Order matters:
---   1. options      leader keys must exist before any mapping or plugin
---   2. pack         must be loaded before the first vim.pack.add (build hooks)
---   3. colorscheme  before anything that defines or reads highlight groups
---   4. ui           after the colorscheme: it derives its colours from highlights
--- Everything else is independent unless its own header says otherwise.

vim.loader.enable() -- cache compiled Lua modules on disk (faster startup)

-- ─────────────────────────────────────────────────────────────────────────────
-- Configuration (no plugins)
-- ─────────────────────────────────────────────────────────────────────────────

require("config.options")
require("config.keymaps")
require("config.autocmds")
require("config.diagnostics")
require("config.format")
require("config.pack")

-- ─────────────────────────────────────────────────────────────────────────────
-- Plugins (vim.pack)
-- ─────────────────────────────────────────────────────────────────────────────

require("plugins.colorscheme")
require("plugins.treesitter")
require("plugins.lsp")
require("plugins.cmp")
require("plugins.autopairs")
require("plugins.explorer")
require("plugins.git")

-- ─────────────────────────────────────────────────────────────────────────────
-- User interface (native modules, no dependencies)
-- ─────────────────────────────────────────────────────────────────────────────

require("ui.bufferline").setup()
require("ui.statusline").setup()
