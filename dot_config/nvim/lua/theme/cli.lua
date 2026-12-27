--- CLI du gestionnaire de thèmes, exécutée via `nvim --headless -u NONE -l cli.lua`.
local source = debug.getinfo(1, "S").source:sub(2)
local nvim_root = vim.fn.fnamemodify(source, ":h:h:h")
package.path = nvim_root .. "/lua/?.lua;" .. nvim_root .. "/lua/?/init.lua;" .. package.path

local core = require("theme.core")

local args = {}
for i = 1, #(_G.arg or {}) do
	table.insert(args, _G.arg[i])
end

local function out(line)
	io.stdout:write(tostring(line) .. "\n")
end

local function err(line)
	io.stderr:write(tostring(line) .. "\n")
end

local function plural(count, singular, plural_form)
	return tostring(count) .. " " .. (count > 1 and plural_form or singular)
end

local function format_spaces(spaces)
	if not spaces or #spaces == 0 then
		return ""
	end
	return " (" .. table.concat(spaces, ", ") .. ")"
end

local function usage()
	out("Usage : theme [list | current | pick | set <nom> | cra | keys sync | keys pull | <nom>]")
	out("")
	out("  cra         Réapplique le thème courant à tous les espaces Cra")
	out("  keys sync   Copie ~/.config/cra/keybindings.json vers Cra (Cra fermé)")
	out("  keys pull   Copie les raccourcis de Cra vers ~/.config/cra/keybindings.json")
	out("")
	for _, entry in ipairs(core.list()) do
		out("  " .. entry.name .. " — " .. entry.label)
	end
end

local function apply_theme(target)
	local result, message = core.apply(target)
	if not result then
		err("theme: " .. tostring(message))
		io.stdout:flush()
		io.stderr:flush()
		os.exit(1)
	end
	out("Thème : " .. result.theme.label .. " (" .. result.name .. ")")
	if result.nvim_only then
		out("Ghostty et Herdr inchangés (thème sans équivalent)")
	end
	if result.cra and result.cra.applied then
		local spaces = result.cra.spaces or {}
		out("Cra : thème appliqué à " .. plural(#spaces, "espace", "espaces") .. format_spaces(spaces))
	end
	for _, warning in ipairs(result.warnings or {}) do
		err("theme: " .. warning)
	end
end

local function apply_cra()
	local result, message = core.apply_cra(core.current())
	if not result then
		err("theme: " .. tostring(message))
		io.stdout:flush()
		io.stderr:flush()
		os.exit(1)
	end
	if not result.applied then
		err("theme: " .. tostring(result.warning or "application à Cra impossible"))
		io.stdout:flush()
		io.stderr:flush()
		os.exit(1)
	end
	local spaces = result.spaces or {}
	out(
		"Cra : "
			.. result.label
			.. " ("
			.. result.name
			.. ") appliqué à "
			.. plural(#spaces, "espace", "espaces")
			.. format_spaces(spaces)
	)
end

local function describe_keybindings(data)
	local parts = {}
	if data.shortcuts > 0 then
		table.insert(parts, plural(data.shortcuts, "surcharge", "surcharges"))
	end
	if data.priorities > 0 then
		table.insert(parts, plural(data.priorities, "priorité", "priorités"))
	end
	if #parts == 0 then
		return "aucune surcharge"
	end
	return table.concat(parts, ", ")
end

local function keys_command(action)
	local cra = require("theme.cra")
	if action == "sync" then
		local data, message = cra.sync_keybindings()
		if not data then
			err("theme: " .. tostring(message))
			io.stdout:flush()
			io.stderr:flush()
			os.exit(1)
		end
		if data.changed then
			out("Raccourcis : synchronisés vers Cra (" .. describe_keybindings(data) .. ")")
		else
			out("Raccourcis : Cra est déjà à jour (" .. describe_keybindings(data) .. ")")
		end
	elseif action == "pull" then
		local data, message = cra.pull_keybindings()
		if not data then
			err("theme: " .. tostring(message))
			io.stdout:flush()
			io.stderr:flush()
			os.exit(1)
		end
		if data.changed then
			out("Raccourcis : source mise à jour depuis Cra (" .. describe_keybindings(data) .. ")")
		else
			out("Raccourcis : source déjà à jour (" .. describe_keybindings(data) .. ")")
		end
	else
		err("theme: action keys inconnue : " .. tostring(action) .. " (attendu : sync ou pull)")
		io.stderr:flush()
		os.exit(1)
	end
end

local cmd = args[1] or "list"

if cmd == "list" then
	local current = core.current()
	for _, entry in ipairs(core.list()) do
		out((entry.name == current and "* " or "  ") .. entry.name .. " — " .. entry.label)
	end
elseif cmd == "list-tsv" then
	local current = core.current()
	for _, entry in ipairs(core.list()) do
		out(entry.name .. "\t" .. entry.label .. "\t" .. (entry.name == current and "● courant" or ""))
	end
elseif cmd == "current" then
	out(core.current())
elseif cmd == "set" or cmd == "apply" then
	if not args[2] then
		err("theme: nom de thème manquant")
		os.exit(1)
	end
	apply_theme(args[2])
elseif cmd == "cra" then
	apply_cra()
elseif cmd == "keys" then
	keys_command(args[2])
elseif cmd == "help" or cmd == "--help" or cmd == "-h" then
	usage()
elseif cmd == "pick" then
	err("theme: utilisez le script ~/.local/bin/theme pour le picker")
	os.exit(1)
elseif core.resolve(cmd) then
	apply_theme(cmd)
else
	err("theme: commande ou thème inconnu : " .. tostring(cmd))
	io.stderr:flush()
	os.exit(1)
end

io.stdout:flush()
io.stderr:flush()
