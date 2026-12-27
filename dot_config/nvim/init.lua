if vim.loader then
	vim.loader.enable()
end

_G.Craftzdog = require("utils")

require("config.options")
require("config.lazy")
