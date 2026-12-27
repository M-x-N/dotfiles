--- Application d'un thème : fichiers Ghostty/Herdr, état partagé, rechargement et Cra.
local registry = require("theme.registry")
local state = require("theme.state")
local cra = require("theme.cra")

local M = {}

local function read_lines(path)
	if vim.fn.filereadable(path) == 0 then
		return {}
	end
	return vim.fn.readfile(path)
end

local function write_lines(path, lines)
	local dir = vim.fn.fnamemodify(path, ":h")
	if vim.fn.isdirectory(dir) == 0 then
		vim.fn.mkdir(dir, "p")
	end
	local ok, err = pcall(vim.fn.writefile, lines, path)
	if not ok then
		return nil, tostring(err)
	end
	return true
end

local function set_kv(lines, key, value)
	local pattern = "^%s*" .. vim.pesc(key) .. "%s*="
	local result = {}
	local replaced = false
	for _, line in ipairs(lines) do
		if line:match(pattern) then
			if not replaced then
				table.insert(result, key .. " = " .. value)
				replaced = true
			end
		else
			table.insert(result, line)
		end
	end
	if not replaced then
		table.insert(result, key .. " = " .. value)
	end
	return result
end

local function set_section_key(lines, section, key, value)
	local header = "^%s*%[" .. vim.pesc(section) .. "%]%s*$"
	local start_idx
	for i, line in ipairs(lines) do
		if line:match(header) then
			start_idx = i
			break
		end
	end
	if not start_idx then
		local result = vim.deepcopy(lines)
		table.insert(result, "")
		table.insert(result, "[" .. section .. "]")
		table.insert(result, key .. " = " .. value)
		return result
	end

	local key_pattern = "^%s*" .. vim.pesc(key) .. "%s*="
	local replaced = false
	local in_section = false
	local result = {}
	for i, line in ipairs(lines) do
		if i == start_idx then
			in_section = true
			table.insert(result, line)
		elseif in_section and line:match("^%s*%[") then
			in_section = false
			table.insert(result, line)
		elseif in_section and line:match(key_pattern) then
			if not replaced then
				table.insert(result, key .. " = " .. value)
				replaced = true
			end
		else
			table.insert(result, line)
		end
	end
	if not replaced then
		table.insert(result, start_idx + 1, key .. " = " .. value)
	end
	return result
end

local function find_exe(candidates, fallbacks)
	for _, name in ipairs(candidates) do
		if vim.fn.executable(name) == 1 then
			return name
		end
	end
	for _, name in ipairs(fallbacks) do
		if vim.fn.executable(name) == 1 then
			return name
		end
	end
	return candidates[1]
end

local function sleep(ms)
	if vim.uv and vim.uv.sleep then
		vim.uv.sleep(ms)
	end
end

local function reload_ghostty(warnings)
	if vim.env.THEME_NO_RELOAD then
		return
	end
	local pgrep = find_exe({ "pgrep" }, { "/usr/bin/pgrep" })
	local pkill = find_exe({ "pkill" }, { "/usr/bin/pkill" })
	local check = vim.system({ pgrep, "-x", "ghostty" }, { text = true }):wait()
	if check.code ~= 0 then
		return
	end
	local res = vim.system({ pkill, "-USR2", "-x", "ghostty" }, { text = true }):wait()
	if res.code ~= 0 then
		table.insert(warnings, "Ghostty n'a pas pu être rechargé (SIGUSR2)")
		return
	end
	sleep(150)
end

local function reload_herdr(warnings)
	if vim.env.THEME_NO_RELOAD then
		return
	end
	if vim.fn.executable("herdr") == 0 then
		table.insert(warnings, "Herdr est introuvable dans le PATH")
		return
	end
	local res = vim.system({ "herdr", "server", "reload-config" }, { text = true }):wait()
	if res.code ~= 0 then
		table.insert(warnings, "Herdr n'a pas pu être rechargé : " .. vim.trim(res.stderr or ""))
		return
	end
	local ok, data = pcall(vim.json.decode, res.stdout or "")
	if ok and type(data) == "table" and type(data.result) == "table" then
		local diagnostics = data.result.diagnostics or {}
		if #diagnostics > 0 then
			for _, diag in ipairs(diagnostics) do
				table.insert(warnings, "Herdr : " .. tostring(diag))
			end
		end
	end
	-- Le thème Herdr `terminal` relit la palette de Ghostty après un SIGWINCH.
	local pkill = find_exe({ "pkill" }, { "/usr/bin/pkill" })
	vim.system({ pkill, "-WINCH", "-x", "herdr" }, { text = true }):wait()
	sleep(100)
end

--- Applique un thème : fichiers de config Ghostty/Herdr, état, rechargement.
---@param name string
---@return table|nil, string|nil
function M.apply(name)
	local canonical = registry.resolve(name)
	if not canonical then
		return nil, "thème inconnu : " .. tostring(name)
	end
	local theme = registry.themes[canonical]
	local p = state.paths()
	local warnings = {}

	if theme.ghostty then
		local lines = read_lines(p.ghostty_theme_file)
		lines = set_kv(lines, "theme", ('"%s"'):format(theme.ghostty.theme))
		lines = set_kv(lines, "background-opacity", theme.ghostty.opacity)
		lines = set_kv(lines, "background-blur-radius", theme.ghostty.blur)
		local ok, err = write_lines(p.ghostty_theme_file, lines)
		if not ok then
			return nil, "écriture de " .. p.ghostty_theme_file .. " impossible : " .. tostring(err)
		end
	end

	if theme.herdr then
		local lines = read_lines(p.herdr_config)
		lines = set_section_key(lines, "theme", "name", ('"%s"'):format(theme.herdr.name))
		local ok, err = write_lines(p.herdr_config, lines)
		if not ok then
			return nil, "écriture de " .. p.herdr_config .. " impossible : " .. tostring(err)
		end
	end

	local tmp_state = p.state_file .. ".tmp"
	local state_ok, state_err = write_lines(tmp_state, { canonical })
	if state_ok then
		local renamed, rename_err = vim.uv.fs_rename(tmp_state, p.state_file)
		if not renamed then
			state_ok, state_err = false, rename_err
		end
	end
	if not state_ok then
		return nil, "écriture de " .. p.state_file .. " impossible : " .. tostring(state_err)
	end

	if theme.ghostty then
		reload_ghostty(warnings)
	end
	if theme.herdr then
		reload_herdr(warnings)
	end

	local result = {
		name = canonical,
		theme = theme,
		nvim_only = theme.ghostty == nil and theme.herdr == nil,
		warnings = warnings,
	}
	if theme.cra then
		local cra_result = cra.apply_theme(theme.cra)
		result.cra = cra_result
		if cra_result.warning then
			table.insert(warnings, cra_result.warning)
		end
	end
	return result
end

--- Réapplique un thème (par défaut le thème courant) à tous les espaces Cra.
---@param name? string
---@return table|nil, string|nil
function M.apply_cra(name)
	if not cra.available() then
		return nil, "Cra est disponible uniquement sur macOS"
	end
	local canonical = registry.resolve(name or state.current())
	if not canonical then
		return nil, "thème inconnu : " .. tostring(name)
	end
	local theme = registry.themes[canonical]
	if not theme.cra then
		return nil, "pas de palette Cra pour " .. canonical
	end
	local result = cra.apply_theme(theme.cra)
	result.name = canonical
	result.label = theme.label
	return result
end

return M
