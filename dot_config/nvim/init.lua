if vim.loader then
	vim.loader.enable()
end

_G.Craftzdog = require("utils")

require("config.options")
require("config.keymaps")
require("config.autocmds")
require("config.diagnostics")
require("config.lsp_keymaps")
require("config.snacks_keymaps")
require("config.git_keymaps")
require("config.commands")
require("config.workarounds")
require("config.lazy")
