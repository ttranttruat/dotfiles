local symbols = require("config.symbols")
local severity = vim.diagnostic.severity

vim.diagnostic.config({
	virtual_text = { prefix = symbols.dot },
	severity_sort = true,
	float = { source = true },
	signs = {
		text = {
			[severity.ERROR] = symbols.dot,
			[severity.WARN] = symbols.dot,
			[severity.INFO] = symbols.dot,
			[severity.HINT] = symbols.dot,
		},
	},
})
