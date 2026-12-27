--- Application des thèmes côté Neovim (colorscheme, tabline, synchro d'état).
local core = require("theme.core")

local M = {}

M.current = nil

local setups = {
	["solarized"] = function()
		require("solarized-osaka").setup({
			style = "vivid",
			transparent = true,
		})
		vim.cmd.colorscheme("solarized-osaka")
	end,
	["catppuccin"] = function()
		require("catppuccin").setup({
			flavour = "mocha",
			transparent_background = true,
		})
		vim.cmd.colorscheme("catppuccin-mocha")
	end,
	["rose-pine"] = function()
		require("rose-pine").setup({
			variant = "main",
			dark_variant = "main",
			styles = {
				transparency = true,
			},
		})
		vim.cmd.colorscheme("rose-pine")
	end,
	["onedark"] = function()
		require("onedark").setup({
			style = "dark",
			transparent = false,
		})
		require("onedark").load()
	end,
	["cyberdream"] = function()
		require("cyberdream").setup({
			transparent = true,
		})
		vim.cmd.colorscheme("cyberdream")
	end,
	["monochrome"] = function()
		vim.cmd.colorscheme("monochrome")
	end,
}

-- Couleurs des onglets, alignées sur chaque colorscheme.
-- Solarized reprend exactement les couleurs historiques (base4/yellow/base0/base02).
local tabline_palettes = {
	["solarized"] = {
		active_fg = "#ffffff",
		active_bg = "#dba500",
		inactive_fg = "#b6c5c6",
		inactive_bg = "#063540",
	},
	["catppuccin"] = {
		active_fg = "#11111b",
		active_bg = "#f9e2af",
		inactive_fg = "#a6adc8",
		inactive_bg = "#313244",
	},
	["rose-pine"] = {
		active_fg = "#191724",
		active_bg = "#f6c177",
		inactive_fg = "#908caa",
		inactive_bg = "#26233a",
	},
	["onedark"] = {
		active_fg = "#282c34",
		active_bg = "#e5c07b",
		inactive_fg = "#abb2bf",
		inactive_bg = "#3b3f4c",
	},
	["cyberdream"] = {
		active_fg = "#16181a",
		active_bg = "#f1ff5e",
		inactive_fg = "#ffffff",
		inactive_bg = "#3c4048",
	},
	["monochrome"] = {
		active_fg = "#101010",
		active_bg = "#ebebeb",
		inactive_fg = "#c6c6c6",
		inactive_bg = "#262626",
	},
}

local function apply_tabline(name)
	local palette = tabline_palettes[name] or tabline_palettes.solarized
	require("utils.tabline").setup(palette)
	pcall(vim.cmd, "redrawtabline")
end

--- Applique uniquement le colorscheme Neovim (sans toucher aux configs externes).
---@param name string
---@return string|nil, string|nil
function M.apply_nvim(name)
	local canonical = core.resolve(name)
	if not canonical then
		return nil, "thème inconnu : " .. tostring(name)
	end
	local setup = setups[canonical]
	if not setup then
		return nil, "colorscheme non configuré pour " .. canonical
	end
	local ok, err = pcall(setup)
	M.current = canonical
	if not ok then
		return nil, tostring(err)
	end
	apply_tabline(canonical)
	return canonical
end

--- Relit le fichier d'état et met à jour Neovim si besoin.
function M.sync_from_state()
	local saved = core.current()
	if saved == M.current then
		return
	end
	local name, err = M.apply_nvim(saved)
	if not name then
		vim.notify("Theme : " .. tostring(err), vim.log.levels.ERROR)
	end
end

local watcher

--- Initialise le thème au démarrage et surveille les changements externes.
function M.setup()
	local saved = core.current()
	local name, err = M.apply_nvim(saved)
	if not name then
		vim.notify("Theme : " .. tostring(err), vim.log.levels.ERROR)
		M.apply_nvim("solarized")
	end

	if watcher then
		watcher:stop()
		watcher:close()
	end
	watcher = vim.uv.new_timer()
	watcher:start(
		500,
		500,
		vim.schedule_wrap(function()
			if not watcher then
				return
			end
			M.sync_from_state()
		end)
	)
	watcher:unref()

	vim.api.nvim_create_autocmd("FocusGained", {
		group = vim.api.nvim_create_augroup("ThemeStateSync", { clear = true }),
		callback = function()
			M.sync_from_state()
		end,
	})

	return M.current
end

--- Change de thème partout (Ghostty, Herdr, Neovim) et dans les autres sessions Neovim.
---@param name string
function M.switch(name)
	local canonical = core.resolve(name)
	if not canonical then
		vim.notify("Theme : thème inconnu : " .. tostring(name), vim.log.levels.ERROR)
		return
	end
	local result, err = core.apply(canonical)
	if not result then
		vim.notify("Theme : " .. tostring(err), vim.log.levels.ERROR)
		return
	end
	local applied, apply_err = M.apply_nvim(canonical)
	if not applied then
		vim.notify("Theme : " .. tostring(apply_err), vim.log.levels.ERROR)
		return
	end
	for _, warning in ipairs(result.warnings or {}) do
		vim.notify("Theme : " .. warning, vim.log.levels.WARN)
	end
	vim.notify("Thème : " .. result.theme.label, vim.log.levels.INFO)
end

--- Ouvre le picker Snacks des thèmes.
function M.picker()
	local current = core.current()
	local items = {}
	for _, entry in ipairs(core.list()) do
		table.insert(items, {
			name = entry.name,
			label = entry.label .. (entry.name == current and "  ●" or ""),
		})
	end
	require("snacks").picker.select(items, {
		prompt = "Thème",
		format_item = function(item)
			return item.label
		end,
	}, function(choice)
		if choice then
			vim.schedule(function()
				M.switch(choice.name)
			end)
		end
	end)
end

--- Liste des noms de thèmes (pour la complétion de commande).
function M.names()
	return vim.deepcopy(core.order)
end

return M
