--- Façade du registre de thèmes, utilisée par Neovim et la CLI `theme`.
local registry = require("theme.registry")
local state = require("theme.state")
local apply = require("theme.apply")

local M = {
	order = registry.order,
	themes = registry.themes,
	aliases = registry.aliases,
	resolve = registry.resolve,
	list = registry.list,
	current = state.current,
	apply = apply.apply,
	apply_cra = apply.apply_cra,
}

return M
