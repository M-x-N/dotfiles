return {
	{
		"neovim/nvim-lspconfig",
		lazy = false,
		dependencies = { "saghen/blink.cmp" },
		config = function()
			local capabilities = {
				workspace = {
					fileOperations = {
						didRename = true,
						willRename = true,
					},
				},
			}
			vim.lsp.config("*", {
				capabilities = require("blink.cmp").get_lsp_capabilities(capabilities),
			})
			vim.lsp.document_color.enable(false)
			vim.lsp.enable({
				"eslint",
				"oxlint",
				"lua_ls",
				"cssls",
				"vtsls",
				"tailwindcss",
				"rust_analyzer",
				"jdtls",
			})
		end,
	},
}
