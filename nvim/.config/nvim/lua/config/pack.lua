local util = require("config.util")
local symbols = require("config.symbols")

local M = {}

-- plugin name -> function(ev) run after install/update. Register it in the
-- plugin's own file BEFORE its vim.pack.add, or a first install misses it.
---@type table<string, fun(ev: table)>
M.hooks = {}

vim.api.nvim_create_autocmd("PackChanged", {
	group = util.augroup("pack_hooks"),
	desc = "Run build hooks after plugin install/update",
	callback = function(ev)
		local data = ev.data
		if data.kind ~= "install" and data.kind ~= "update" then
			return
		end

		local hook = M.hooks[data.spec.name]
		if not hook then
			return
		end

		if not data.active then
			pcall(vim.cmd.packadd, data.spec.name)
		end

		local ok, err = pcall(hook, ev)
		if not ok then
			vim.notify(("Pack hook for %s failed:\n%s"):format(data.spec.name, err), vim.log.levels.ERROR)
		end
	end,
})

local function plugin_names()
	local names = {}
	for _, p in ipairs(vim.pack.get()) do
		names[#names + 1] = p.spec.name
	end
	table.sort(names)
	return names
end

-- A Lua `complete` function behaves like `customlist`: Neovim does not filter its result.
local function complete_plugins(arg_lead)
	return vim.tbl_filter(function(name)
		return vim.startswith(name, arg_lead)
	end, plugin_names())
end

vim.api.nvim_create_user_command("PackUpdate", function(cmd)
	vim.pack.update(#cmd.fargs > 0 and cmd.fargs or nil, { force = cmd.bang })
end, {
	nargs = "*",
	bang = true,
	complete = complete_plugins,
	desc = "Update plugins (! skips the review step)",
})

vim.api.nvim_create_user_command("PackRestore", function(cmd)
	vim.pack.update(nil, { target = "lockfile", force = cmd.bang })
end, { bang = true, desc = "Restore plugins to the lockfile revisions (! skips the review step)" })

vim.api.nvim_create_user_command("PackList", function()
	local plugins = vim.pack.get()
	table.sort(plugins, function(a, b)
		return a.spec.name < b.spec.name
	end)

	local lines = {}
	for _, p in ipairs(plugins) do
		local v = p.spec.version
		local version = (v == nil and "default") or (type(v) == "string" and v) or "version range"
		lines[#lines + 1] = ("%s %-32s %s"):format(p.active and symbols.dot or "○", p.spec.name, version)
	end
	vim.api.nvim_echo({ { table.concat(lines, "\n") } }, true, {})
end, { desc = "List managed plugins (" .. symbols.dot .. " loaded, ○ installed only)" })

-- Run from a fresh session: a plugin added lazily or conditionally and not yet
-- added in this session looks stale.
vim.api.nvim_create_user_command("PackClean", function()
	local stale = {}
	for _, p in ipairs(vim.pack.get()) do
		if not p.active then
			stale[#stale + 1] = p.spec.name
		end
	end

	if #stale == 0 then
		vim.notify("PackClean: nothing to remove", vim.log.levels.INFO)
		return
	end

	table.sort(stale)
	local prompt = "Delete these plugins from disk?\n" .. table.concat(stale, "\n")
	if vim.fn.confirm(prompt, "&Yes\n&No", 2) == 1 then
		vim.pack.del(stale)
	end
end, { desc = "Delete plugins no longer in the config" })

return M
