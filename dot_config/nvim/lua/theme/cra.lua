--- Application du thème et synchronisation des raccourcis de Cra.
--- Cra relit sidebar.json et keybindings.json uniquement au lancement : on ne touche
--- à ses fichiers que lorsqu'il est fermé, sinon un simple avertissement est renvoyé.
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

local function helper_path()
	local source = debug.getinfo(1, "S").source:sub(2)
	if source:sub(1, 1) ~= "/" then
		source = vim.fn.fnamemodify(source, ":p")
	end
	return vim.fn.fnamemodify(source, ":h") .. "/cra_sync.py"
end

local function python()
	if vim.fn.executable("python3") == 1 then
		return "python3"
	end
	if vim.fn.executable("/usr/bin/python3") == 1 then
		return "/usr/bin/python3"
	end
	return nil
end

local function run_helper(args)
	local py = python()
	if not py then
		return nil, "python3 introuvable"
	end
	local cmd = { py, helper_path() }
	for _, value in ipairs(args) do
		table.insert(cmd, value)
	end
	local res = vim.system(cmd, { text = true }):wait()
	if res.code ~= 0 then
		local message = vim.trim(res.stderr or "")
		if message == "" then
			message = "échec de l'aide Cra (code " .. tostring(res.code) .. ")"
		end
		return nil, message
	end
	local ok, data = pcall(vim.json.decode, res.stdout or "")
	if not ok or type(data) ~= "table" then
		return nil, "réponse illisible de l'aide Cra"
	end
	return data
end

--- Cra n'existe que sur macOS ; les autres plateformes ignorent silencieusement le thème.
---@return boolean
function M.available()
	return vim.fn.has("mac") == 1
end

---@return { dir: string, sidebar: string, keybindings: string, keybindings_source: string }
function M.paths()
	local dir = env_path("THEME_CRA_DIR", vim.fn.expand("~/Library/Application Support/cra"))
	return {
		dir = dir,
		sidebar = dir .. "/sidebar.json",
		keybindings = dir .. "/keybindings.json",
		keybindings_source = env_path("THEME_CRA_KEYBINDINGS_SOURCE", vim.fn.expand("~/.config/cra/keybindings.json")),
	}
end

--- Cra est-il ouvert ? THEME_CRA_RUNNING=0/1 force la réponse (tests isolés).
---@return boolean
function M.is_running()
	local override = vim.env.THEME_CRA_RUNNING
	if override == "1" or override == "true" then
		return true
	end
	if override == "0" or override == "false" then
		return false
	end
	local pgrep = vim.fn.executable("pgrep") == 1 and "pgrep" or "/usr/bin/pgrep"
	local res = vim.system({ pgrep, "-x", "Cra" }, { text = true }):wait()
	return res.code == 0
end

--- Construit le thème Cra (aplat, sans grain) depuis l'entrée du registre.
---@param spec { background: string, accent?: string }
---@return table|nil
function M.payload(spec)
	if type(spec) ~= "table" or type(spec.background) ~= "string" then
		return nil
	end
	local accent = spec.accent or spec.background
	return {
		colors = { spec.background, spec.background },
		intensity = 1,
		noise = 0,
		appearance = "dark",
		vibrant = false,
		solid = true,
		accent = accent,
	}
end

--- Applique la palette Cra à tous les espaces de sidebar.json.
---@param spec { background: string, accent?: string }
---@return { applied: boolean, warning?: string, running?: boolean, spaces?: string[] }
function M.apply_theme(spec)
	if not M.available() then
		return { applied = false, unavailable = true }
	end
	local payload = M.payload(spec)
	if not payload then
		return { applied = false, warning = "Cra : palette absente du registre" }
	end
	local p = M.paths()
	if vim.fn.filereadable(p.sidebar) == 0 then
		return { applied = false, warning = "Cra : " .. p.sidebar .. " introuvable" }
	end
	if M.is_running() then
		return {
			applied = false,
			running = true,
			warning = "Cra est ouvert : thème non appliqué. Quitte Cra puis lance `theme cra`.",
		}
	end
	local data, err = run_helper({ "apply-theme", p.sidebar, vim.json.encode(payload) })
	if not data then
		return { applied = false, warning = "Cra : " .. tostring(err) }
	end
	return { applied = true, spaces = data.spaces or {} }
end

--- Copie la source des raccourcis vers Cra (Cra fermé).
---@return table|nil, string|nil
function M.sync_keybindings()
	if not M.available() then
		return nil, "Cra est disponible uniquement sur macOS"
	end
	local p = M.paths()
	if vim.fn.filereadable(p.keybindings_source) == 0 then
		return nil, "source des raccourcis introuvable : " .. p.keybindings_source
	end
	if M.is_running() then
		return nil, "Cra est ouvert : raccourcis non synchronisés. Quitte Cra puis relance `theme keys sync`."
	end
	local data, err = run_helper({ "sync-keys", p.keybindings_source, p.keybindings })
	if not data then
		return nil, err
	end
	return data
end

--- Copie les raccourcis de Cra vers la source (récupère les modifications faites dans l'interface).
---@return table|nil, string|nil
function M.pull_keybindings()
	if not M.available() then
		return nil, "Cra est disponible uniquement sur macOS"
	end
	local p = M.paths()
	local data, err = run_helper({ "pull-keys", p.keybindings, p.keybindings_source })
	if not data then
		return nil, err
	end
	return data
end

return M
