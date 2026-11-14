---@type vim.lsp.Config
return {
	-- Replaces the default cmd; "clangd" is resolved through PATH (Mason prepends its bin directory).
	-- Placeholders are snippets, which are disabled (see lua/plugins/cmp.lua).
	cmd = { "clangd", "--function-arg-placeholders=false" },
}
