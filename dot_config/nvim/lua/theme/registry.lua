--- Registre des thèmes partagés entre Ghostty, Herdr et Neovim.
--- Ce module n'utilise pas de plugins et peut tourner sous `nvim -l` (CLI `theme`).
local M = {}

M.order = { "solarized", "catppuccin", "rose-pine", "onedark", "cyberdream", "monochrome" }

M.themes = {
	["solarized"] = {
		label = "Solarized (défaut)",
		ghostty = { theme = "Solarized Dark - Vivid", opacity = "0.8", blur = "20" },
		herdr = { name = "solarized" },
		nvim = { colorscheme = "solarized-osaka" },
		cra = { background = "#002b36", accent = "#268bd2" },
	},
	["catppuccin"] = {
		label = "Catppuccin Mocha",
		ghostty = { theme = "Catppuccin Mocha", opacity = "0.8", blur = "20" },
		herdr = { name = "catppuccin" },
		nvim = { colorscheme = "catppuccin-mocha" },
		cra = { background = "#1e1e2e", accent = "#cba6f7" },
	},
	["rose-pine"] = {
		label = "Rosé Pine",
		ghostty = { theme = "Rose Pine", opacity = "0.8", blur = "20" },
		herdr = { name = "rose-pine" },
		nvim = { colorscheme = "rose-pine" },
		cra = { background = "#191724", accent = "#c4a7e7" },
	},
	["onedark"] = {
		label = "One Dark (opaque)",
		ghostty = { theme = "One Dark Classic - Dark", opacity = "1.0", blur = "0" },
		herdr = { name = "one-dark" },
		nvim = { colorscheme = "onedark" },
		cra = { background = "#282c34", accent = "#61afef" },
	},
	["cyberdream"] = {
		label = "Cyberdream",
		ghostty = { theme = "Cyberdream", opacity = "0.8", blur = "20" },
		herdr = { name = "terminal" },
		nvim = { colorscheme = "cyberdream" },
		cra = { background = "#16181a", accent = "#5ea1ff" },
	},
	["monochrome"] = {
		label = "Monochrome (sans Ghostty/Herdr)",
		ghostty = nil,
		herdr = nil,
		nvim = { colorscheme = "monochrome" },
		cra = { background = "#101010", accent = "#ebebeb" },
	},
}

M.aliases = {
	["default"] = "solarized",
	["solarized-dark"] = "solarized",
	["solarized-osaka"] = "solarized",
	["catppuccin-mocha"] = "catppuccin",
	["mocha"] = "catppuccin",
	["rosepine"] = "rose-pine",
	["one-dark"] = "onedark",
	["one_dark"] = "onedark",
	["mono"] = "monochrome",
}

---@param name string
---@return string|nil
function M.resolve(name)
	if type(name) ~= "string" then
		return nil
	end
	local normalized = vim.trim(name):lower():gsub("[%s_]+", "-")
	if M.themes[normalized] then
		return normalized
	end
	return M.aliases[normalized]
end

---@return { name: string, label: string, nvim_only: boolean, opaque: boolean }[]
function M.list()
	local items = {}
	for _, name in ipairs(M.order) do
		local theme = M.themes[name]
		table.insert(items, {
			name = name,
			label = theme.label,
			nvim_only = theme.ghostty == nil and theme.herdr == nil,
			opaque = theme.ghostty ~= nil and theme.ghostty.opacity == "1.0",
		})
	end
	return items
end

return M
