local icons = require("utils.icons")

return {
	{
		"saghen/blink.cmp",
		lazy = false,
		version = "^1",
		dependencies = { "saghen/blink.lib" },
		build = function()
			require("blink.cmp").build():pwait()
		end,
		opts = {
			snippets = {
				preset = "default",
			},
			completion = {
				accept = {
					auto_brackets = { enabled = true },
				},
				menu = {
					border = "none",
					draw = {
						treesitter = { "lsp" },
					},
				},
				documentation = {
					auto_show = true,
					auto_show_delay_ms = 200,
				},
				ghost_text = {
					enabled = vim.g.ai_cmp,
				},
			},
			cmdline = {
				enabled = true,
				keymap = {
					preset = "cmdline",
					["<Right>"] = false,
					["<Left>"] = false,
				},
				completion = {
					list = { selection = { preselect = false } },
					menu = {
						auto_show = function()
							return vim.fn.getcmdtype() == ":"
						end,
					},
					ghost_text = { enabled = true },
				},
			},
			keymap = {
				preset = "enter",
				["c-y"] = { "select_and_accept" },
			},
			appearance = {
				kind_icons = icons.kinds,
			},
		},
	},
	{
		"nvim-mini/mini.pairs",
		event = "InsertEnter",
		opts = {
			modes = { insert = true, command = true, terminal = false },
		},
	},
	{
		"craftzdog/mini.diff",
		branch = "feat/grouping",
		event = "VeryLazy",
		opts = {
			view = {
				overlay_style = "hunk",
			},
			mappings = {
				goto_next = "]c",
				goto_prev = "[c",
			},
		},
	},
	{
		"folke/todo-comments.nvim",
		event = "VeryLazy",
		opts = {},
	},
	{
		"lewis6991/gitsigns.nvim",
		event = { "BufReadPre", "BufNewFile" },
		opts = {},
	},
	{
		"linrongbin16/gitlinker.nvim",
		event = "VeryLazy",
		opts = {},
	},
	{
		"stevearc/conform.nvim",
		lazy = false,
		opts = {
			default_format_opts = {
				timeout_ms = 3000,
				async = false,
				quiet = false,
				lsp_format = "fallback",
			},
			formatters_by_ft = {
				javascript = { lsp_format = "prefer", filter = function(client) return client.name == "eslint" end },
				typescript = { lsp_format = "prefer", filter = function(client) return client.name == "eslint" end },
				javascriptreact = { lsp_format = "prefer", filter = function(client) return client.name == "eslint" end },
				typescriptreact = { lsp_format = "prefer", filter = function(client) return client.name == "eslint" end },
				json = { "oxfmt", "prettierd", "prettier", stop_after_first = true },
				css = { "oxfmt", "prettierd", "prettier", stop_after_first = true },
				html = { "oxfmt", "prettierd", "prettier", stop_after_first = true },
				markdown = { "oxfmt", "prettierd", "prettier", stop_after_first = true },
				yaml = { "oxfmt", "prettierd", "prettier", stop_after_first = true },
				less = { "oxfmt", "prettierd", "prettier", stop_after_first = true },
				scss = { "oxfmt", "prettierd", "prettier", stop_after_first = true },
				["markdown.mdx"] = { "oxfmt", "prettierd", "prettier", stop_after_first = true },
				lua = { "stylua" },
				sh = { "shfmt" },
				fish = { "fish_indent" },
			},
			formatters = {
				oxfmt = {
					require_cwd = true,
				},
			},
			format_on_save = function(bufnr)
				if vim.b[bufnr].disable_autoformat then
					return
				end
				return {
					timeout_ms = 500,
					lsp_fallback = true,
				}
			end,
		},
	},
	{
		"brenoprata10/nvim-highlight-colors",
		event = { "BufReadPost", "BufNewFile" },
		opts = {
			render = "background",
			enable_hex = true,
			enable_short_hex = true,
			enable_rgb = true,
			enable_hsl = true,
			enable_hsl_without_function = true,
			enable_ansi = true,
			enable_var_usage = true,
			enable_tailwind = false,
		},
	},
}
