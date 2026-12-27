--- Chemins et lecture de l'état courant du thème (fichier local non versionné).
local registry = require("theme.registry")

local M = {}

local function expand(path)
	if path:sub(1, 1) == "~" then
		return vim.fn.expand("~") .. path:sub(2)
	end
	return path
end

local function env_path(name, default)
	local value = vim.env[name]
	if value and value ~= "" then
		return expand(value)
	end
	return default
end

local function config_path(sub)
	return vim.fn.expand("~/.config") .. "/" .. sub
end

---@return { ghostty_config: string, ghostty_theme_file: string, herdr_config: string, state_file: string }
function M.paths()
	local ghostty_config = env_path("THEME_GHOSTTY_CONFIG", config_path("ghostty/config"))
	return {
		ghostty_config = ghostty_config,
		ghostty_theme_file = env_path(
			"THEME_GHOSTTY_THEME_FILE",
			vim.fn.fnamemodify(ghostty_config, ":h") .. "/theme.conf"
		),
		herdr_config = env_path("THEME_HERDR_CONFIG", config_path("herdr/config.toml")),
		state_file = env_path("THEME_STATE_FILE", config_path("theme/current")),
	}
end

---@return string
function M.current()
	local state_path = M.paths().state_file
	if vim.fn.filereadable(state_path) == 1 then
		local ok, lines = pcall(vim.fn.readfile, state_path)
		if ok and lines and lines[1] then
			local resolved = registry.resolve(lines[1])
			if resolved then
				return resolved
			end
		end
	end
	return "solarized"
end

return M
