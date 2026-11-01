--- lua/config/pack.lua
---
--- Support module for `vim.pack`, the built-in plugin manager (Neovim 0.12+).
--- It does NOT install plugins itself: each lua/plugins/*.lua file calls
--- `vim.pack.add`. This module provides what vim.pack deliberately leaves to
--- the user:
---
---   1. Build hooks   Run a command after a plugin is installed or updated
---                    (e.g. `:TSUpdate` for nvim-treesitter).
---   2. Commands      :PackUpdate, :PackRestore, :PackList, :PackClean.
---
--- Registering a hook (in the plugin's own file, BEFORE its vim.pack.add):
---
---       local pack = require("config.pack")
---       pack.hooks["nvim-treesitter"] = function() vim.cmd("TSUpdate") end
---
--- Requiring this module from the plugin file is what guarantees that the
--- PackChanged autocmd already exists when the first install happens, so the
--- hook of a first-time install is never missed. init.lua also requires it,
--- before any plugin file.
---
--- Basic vim.pack workflow
---   * Plugins live in  stdpath("data")/site/pack/core/opt
---   * The lockfile is  nvim-pack-lock.json in your config directory (commit it).
---   * Install:   add a spec to a `vim.pack.add({...})` call and restart.
---   * Update:    :PackUpdate   (see :h vim.pack.update() for the review step)
---   * Sync:      :PackRestore  (new machine / after pulling a newer lockfile)
---   * Remove:    delete its spec from your config, restart, then :PackClean.
---                (A plugin whose spec is still in your config is reinstalled.)

local M = {}

-- ─────────────────────────────────────────────────────────────────────────────
-- Build hooks
-- ─────────────────────────────────────────────────────────────────────────────

--- Map: plugin name -> function(ev) run after "install" and "update".
--- `ev.data` has: kind ("install"|"update"|"delete"), spec, path, active.
--- The plugin is loaded (`:packadd`) before its hook runs if it is not active
--- yet, so hooks may call the plugin's commands and Lua modules.
---@type table<string, fun(ev: table)>
M.hooks = {}

vim.api.nvim_create_autocmd("PackChanged", {
	group = vim.api.nvim_create_augroup("user_pack_hooks", { clear = true }),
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

-- ─────────────────────────────────────────────────────────────────────────────
-- Commands
-- ─────────────────────────────────────────────────────────────────────────────

---@return string[]
local function plugin_names()
	local names = {}
	for _, p in ipairs(vim.pack.get()) do
		names[#names + 1] = p.spec.name
	end
	table.sort(names)
	return names
end

--- Command completion. A Lua `complete` function behaves like `customlist`:
--- Neovim does NOT filter its result, so it must filter by the typed prefix.
---@param arg_lead string
---@return string[]
local function complete_plugins(arg_lead)
	return vim.tbl_filter(function(name)
		return vim.startswith(name, arg_lead)
	end, plugin_names())
end

-- :PackUpdate [plugin ...]   update all plugins, or only the named ones.
-- :PackUpdate!               apply updates without the review step.
vim.api.nvim_create_user_command("PackUpdate", function(cmd)
	vim.pack.update(#cmd.fargs > 0 and cmd.fargs or nil, { force = cmd.bang })
end, {
	nargs = "*",
	bang = true,
	complete = complete_plugins,
	desc = "Update plugins (! skips the review step)",
})

-- :PackRestore   set plugins to the revisions recorded in the lockfile.
-- :PackRestore!  apply without the review step.
vim.api.nvim_create_user_command("PackRestore", function(cmd)
	vim.pack.update(nil, { target = "lockfile", force = cmd.bang })
end, { bang = true, desc = "Restore plugins to the lockfile revisions (! skips the review step)" })

-- :PackList   show every managed plugin; ● = loaded in this session, ○ = installed only.
vim.api.nvim_create_user_command("PackList", function()
	local plugins = vim.pack.get()
	table.sort(plugins, function(a, b)
		return a.spec.name < b.spec.name
	end)

	local lines = {}
	for _, p in ipairs(plugins) do
		local v = p.spec.version
		local version = (v == nil and "default") or (type(v) == "string" and v) or "version range"
		lines[#lines + 1] = ("%s %-32s %s"):format(p.active and "●" or "○", p.spec.name, version)
	end
	vim.api.nvim_echo({ { table.concat(lines, "\n") } }, true, {})
end, { desc = "List managed plugins" })

-- :PackClean   delete plugins that are on disk but were not added in THIS
--              session. Run it from a fresh session with your full config:
--              a plugin that your config adds lazily or conditionally and has
--              not added yet looks stale. You are shown the list and asked first.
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
