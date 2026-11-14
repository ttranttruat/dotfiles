vim.pack.add({
	{
		src = "https://github.com/saghen/blink.cmp",
		version = vim.version.range("1.*"),
	},
})

require("blink.cmp").setup({
	keymap = {
		preset = "none",

		["<C-space>"] = { "show", "show_documentation", "hide_documentation" },
		["<C-e>"] = { "hide", "fallback" },

		["<CR>"] = { "accept", "fallback" },
		["<C-y>"] = { "select_and_accept" },

		["<Tab>"] = { "select_next", "fallback" },
		["<S-Tab>"] = { "select_prev", "fallback" },
		["<C-n>"] = { "select_next", "fallback_to_mappings" },
		["<C-p>"] = { "select_prev", "fallback_to_mappings" },
		["<Down>"] = { "select_next", "fallback" },
		["<Up>"] = { "select_prev", "fallback" },

		["<C-b>"] = { "scroll_documentation_up", "fallback" },
		["<C-f>"] = { "scroll_documentation_down", "fallback" },

		["<C-k>"] = { "show_signature", "hide_signature", "fallback" },
	},

	completion = {
		list = { selection = { preselect = false, auto_insert = false } },
		documentation = {
			auto_show = true,
			auto_show_delay_ms = 300,
			window = { border = "rounded" },
		},
		ghost_text = { enabled = true },
		menu = {
			border = "rounded",
			draw = {
				columns = {
					{ "label", "label_description", gap = 1 },
					{ "kind" },
				},
			},
		},
	},

	sources = {
		default = { "lsp", "path", "buffer" },
		providers = {
			lsp = {
				transform_items = function(_, items)
					local snippet = vim.lsp.protocol.CompletionItemKind.Snippet
					return vim.tbl_filter(function(item)
						return item.kind ~= snippet
					end, items)
				end,
			},
		},
	},

	signature = { enabled = true, window = { border = "rounded" } },
})

local capabilities = require("blink.cmp").get_lsp_capabilities()
capabilities.textDocument.completion.completionItem.snippetSupport = false

vim.lsp.config("*", { capabilities = capabilities })
