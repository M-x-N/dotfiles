local ensure_installed = {
	"astro",
	"bash",
	"c",
	"cmake",
	"cpp",
	"css",
	"diff",
	"fish",
	"gitignore",
	"go",
	"graphql",
	"html",
	"http",
	"java",
	"javascript",
	"jsdoc",
	"json",
	"lua",
	"luadoc",
	"luap",
	"markdown",
	"markdown_inline",
	"php",
	"printf",
	"python",
	"query",
	"regex",
	"rust",
	"scss",
	"sql",
	"svelte",
	"toml",
	"tsx",
	"typescript",
	"vim",
	"vimdoc",
	"xml",
	"yaml",
}

return {
	{
		"nvim-treesitter/nvim-treesitter",
		lazy = false,
		build = ":TSUpdate",
	},
	{
		"mks-h/treesitter-autoinstall.nvim",
		lazy = false,
		dependencies = { "nvim-treesitter/nvim-treesitter" },
		config = function()
			local TS = require("nvim-treesitter")
			if vim.fn.has("win32") == 1 and vim.fn.executable("cl.exe") == 0 then
				vim.env.CC = "gcc"
			end
			if vim.fn.executable("tree-sitter") == 1 then
				TS.install(ensure_installed)
			else
				vim.notify("tree-sitter CLI introuvable : lance `mise install`", vim.log.levels.WARN)
			end

			require("treesitter-autoinstall").setup()

			-- MDX has no parser of its own; render it with the Markdown one.
			vim.filetype.add({
				extension = { mdx = "mdx" },
			})
			vim.treesitter.language.register("markdown", "mdx")

			local group = vim.api.nvim_create_augroup("TreesitterStart", { clear = true })
			vim.api.nvim_create_autocmd("FileType", {
				group = group,
				callback = function(ev)
					local lang = vim.treesitter.language.get_lang(ev.match)
					if not lang or not vim.treesitter.language.add(lang) then
						return
					end
					vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
				end,
			})
		end,
	},
}
