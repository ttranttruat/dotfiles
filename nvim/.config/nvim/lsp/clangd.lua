--- lsp/clangd.lua
---
--- clangd settings (C/C++). Merged on top of nvim-lspconfig's lsp/clangd.lua;
--- enabled in lua/plugins/lsp.lua.
---
--- clangd needs a compile_commands.json (or compile_flags.txt) at the project
--- root to understand include paths and defines.

---@type vim.lsp.Config
return {
	-- Overrides the default cmd. "clangd" is resolved through PATH, and Mason
	-- prepends its bin directory to PATH, so the Mason install is used.
	cmd = {
		"clangd",
		"--background-index",                -- index the whole project in the background (default)
		"--clang-tidy",                      -- run clang-tidy checks as diagnostics (default)
		"--header-insertion=iwyu",           -- auto-add #include for completed symbols (default)
		"--completion-style=detailed",       -- show full signatures in the menu (default)
		"--function-arg-placeholders=false", -- no argument placeholders (they are snippets, which are disabled)
	},
}
