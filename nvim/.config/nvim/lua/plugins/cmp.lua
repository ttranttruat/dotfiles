--- lua/plugins/cmp.lua
---
--- Completion: blink.cmp, plus the LSP capabilities advertised to servers.
---
--- Design: snippets are disabled everywhere. There is no "snippets" source,
--- LSP items of kind Snippet are dropped, and snippetSupport is off so servers
--- send plain text instead of snippet syntax ("$1", "${2:arg}" placeholders).
---
--- Requires: Neovim 0.12+ (vim.pack, vim.lsp.config).
--- Load order: any, as long as it runs before the first LSP client starts
--- (vim.lsp.config("*") is resolved when a server starts, not when it is set).

vim.pack.add({
	{
		src = "https://github.com/saghen/blink.cmp",
		version = vim.version.range("1.*"), -- release tags only (they ship a prebuilt fuzzy-matcher binary)
	},
})

require("blink.cmp").setup({
	-- ─────────────────────────────────────────────────────────────────────────
	-- Keymaps (insert mode)
	--
	-- Each key is a list of actions tried in order; the first one that returns
	-- true wins. "fallback" runs whatever the key did before blink.cmp.
	-- ─────────────────────────────────────────────────────────────────────────

	keymap = {
		preset = "none", -- no preset: every key is defined below

		-- open the menu; once open, toggle the documentation window
		["<C-space>"] = { "show", "show_documentation", "hide_documentation" },
		["<C-e>"] = { "hide", "fallback" }, -- close the menu

		-- Accept only an item that is actually selected: with preselect off,
		-- <CR> on a closed/unselected menu inserts a normal newline.
		["<CR>"] = { "accept", "fallback" },
		["<C-y>"] = { "select_and_accept" }, -- select the first item if none, then accept

		["<Tab>"] = { "select_next", "fallback" },   -- menu closed: a real <Tab> (expandtab is off)
		["<S-Tab>"] = { "select_prev", "fallback" },
		["<C-n>"] = { "select_next", "fallback_to_mappings" },
		["<C-p>"] = { "select_prev", "fallback_to_mappings" },
		["<Down>"] = { "select_next", "fallback" },
		["<Up>"] = { "select_prev", "fallback" },

		["<C-b>"] = { "scroll_documentation_up", "fallback" },
		["<C-f>"] = { "scroll_documentation_down", "fallback" },

		["<C-k>"] = { "show_signature", "hide_signature", "fallback" }, -- toggle signature help
	},

	-- ─────────────────────────────────────────────────────────────────────────
	-- Completion menu
	-- ─────────────────────────────────────────────────────────────────────────

	completion = {
		list = {
			selection = {
				preselect = false,   -- do not select the first item automatically
				auto_insert = false, -- do not write the item into the buffer while moving over it
			},
		},
		documentation = {
			auto_show = true,         -- show docs for the selected item...
			auto_show_delay_ms = 300, -- ...after this delay
			window = { border = "rounded" },
		},
		-- Inline preview of the selected item. Nothing is selected until
		-- <Tab>/<C-n> (preselect is off), so it only appears after navigating.
		ghost_text = { enabled = true },
		menu = {
			border = "rounded",
			draw = {
				columns = {
					{ "label", "label_description", gap = 1 },
					{ "kind" }, -- kind as text (no icon column: no Nerd Font needed)
				},
			},
		},
	},

	-- ─────────────────────────────────────────────────────────────────────────
	-- Sources
	-- ─────────────────────────────────────────────────────────────────────────

	sources = {
		default = { "lsp", "path", "buffer" }, -- the default list minus "snippets"
		providers = {
			lsp = {
				-- some servers (lua_ls, ...) still send Snippet items even without snippetSupport
				transform_items = function(_, items)
					local snippet = vim.lsp.protocol.CompletionItemKind.Snippet
					return vim.tbl_filter(function(item)
						return item.kind ~= snippet
					end, items)
				end,
			},
		},
	},

	-- ─────────────────────────────────────────────────────────────────────────
	-- Signature help & fuzzy matching
	-- ─────────────────────────────────────────────────────────────────────────

	signature = { enabled = true, window = { border = "rounded" } },

	-- use the Rust matcher; fall back to Lua with a warning if the binary is missing (plugin default)
	fuzzy = { implementation = "prefer_rust_with_warning" },
})

-- ─────────────────────────────────────────────────────────────────────────────
-- LSP capabilities
-- ─────────────────────────────────────────────────────────────────────────────

-- Applied to every server through the "*" config; Neovim merges it over its
-- own default client capabilities when a client starts.
local capabilities = require("blink.cmp").get_lsp_capabilities()
capabilities.textDocument.completion.completionItem.snippetSupport = false -- servers must send plain text

vim.lsp.config("*", {
	capabilities = capabilities,
})
