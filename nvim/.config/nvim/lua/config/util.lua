local M = {}

---@param mode string|string[]
---@param lhs string
---@param rhs string|function
---@param desc string
---@param opts? table
function M.map(mode, lhs, rhs, desc, opts)
	vim.keymap.set(mode, lhs, rhs, vim.tbl_extend("force", { desc = desc, silent = true }, opts or {}))
end

---@param bufnr integer
function M.buf_map(bufnr)
	return function(mode, lhs, rhs, desc)
		M.map(mode, lhs, rhs, desc, { buffer = bufnr })
	end
end

---@param name string
---@return integer
function M.augroup(name)
	return vim.api.nvim_create_augroup("user_" .. name, { clear = true })
end

---@param s string
---@return string
function M.escape(s)
	return (s:gsub("%%", "%%%%"))
end

---@param path string
---@return string
function M.strip_scheme(path)
	return (path:gsub("^%w+://", ""):gsub("/+$", ""))
end

---@param name string
---@param render fun(): string
---@param fallback string
---@return fun(): string
function M.safe_render(name, render, fallback)
	local reported = false

	return function()
		local ok, result = pcall(render)
		if ok then
			return result
		end

		if not reported then
			reported = true
			vim.schedule(function()
				vim.notify(name .. " render error: " .. tostring(result), vim.log.levels.ERROR)
			end)
		end
		return fallback
	end
end

return M
