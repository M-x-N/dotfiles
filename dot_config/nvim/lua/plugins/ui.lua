local icons = require("utils.icons")
local lualine_utils = require("utils.lualine")
local lazygit_utils = require("utils.lazygit")

return {
	{
		"nvim-mini/mini.icons",
		lazy = false,
		priority = 950,
		config = function()
			require("mini.icons").setup()
			require("mini.icons").mock_nvim_web_devicons()
		end,
	},
	{
		"folke/snacks.nvim",
		lazy = false,
		priority = 900,
		opts = {
			indent = { enabled = true },
			scroll = { enabled = false },
			picker = {
				enabled = true,
				sources = {
					files = { hidden = true },
					grep = { hidden = true },
				},
			},
			notifier = { enabled = true },
			statuscolumn = { enabled = true },
			words = { enabled = true },
			lazygit = {
				enabled = true,
				configure = true,
				config = {
					os = {
						edit = lazygit_utils.edit_command(),
						editAtLine = lazygit_utils.edit_command({ at_line = true }),
					},
				},
				theme = {
					activeBorderColor = { fg = "WarningMsg", bold = true },
				},
			},
		},
		config = function(_, opts)
			require("snacks").setup(opts)
			require("theme").setup()
			vim.o.showtabline = 1
			vim.o.tabline = "%!v:lua.require('utils.tabline').render()"
		end,
	},
	{
		"rachartier/tiny-cmdline.nvim",
		event = "VeryLazy",
		opts = {
			position = { y = "20%" },
		},
	},
	{
		"nvim-lualine/lualine.nvim",
		lazy = false,
		priority = 850,
		dependencies = { "nvim-mini/mini.icons" },
		opts = {
			options = {
				theme = "auto",
				globalstatus = true,
				disabled_filetypes = { statusline = { "dashboard", "alpha", "ministarter", "snacks_dashboard" } },
				refresh = {
					events = {
						"WinEnter",
						"BufEnter",
						"BufWritePost",
						"SessionLoadPost",
						"FileChangedShellPost",
						"VimResized",
						"Filetype",
						"CursorMoved",
						"CursorMovedI",
						"ModeChanged",
						"RecordingEnter",
						"RecordingLeave",
					},
				},
			},
			sections = {
				lualine_a = { "mode" },
				lualine_b = { "branch" },
				lualine_c = {
					lualine_utils.root_dir(),
					{ "filetype", icon_only = true, separator = "", padding = { left = 1, right = 0 } },
					{
						lualine_utils.pretty_path({
							length = 0,
							relative = "cwd",
							modified_hl = "MatchParen",
							directory_hl = "",
							filename_hl = "Bold",
							modified_sign = "",
							readonly_icon = " 󰌾 ",
						}),
					},
				},
				lualine_x = {
					lualine_utils.macro_recording(),
					{
						"diagnostics",
						symbols = {
							error = icons.diagnostics.Error,
							warn = icons.diagnostics.Warn,
							info = icons.diagnostics.Info,
							hint = icons.diagnostics.Hint,
						},
					},
					{
						"diff",
						symbols = {
							added = icons.git.added,
							modified = icons.git.modified,
							removed = icons.git.removed,
						},
						source = function()
							local gitsigns = vim.b.gitsigns_status_dict
							if gitsigns then
								return {
									added = gitsigns.added,
									modified = gitsigns.changed,
									removed = gitsigns.removed,
								}
							end
						end,
					},
				},
				lualine_y = {
					{ "progress", separator = " ", padding = { left = 1, right = 1 } },
				},
				lualine_z = {
					{ "location", padding = { left = 1, right = 1 } },
				},
			},
		},
	},
	{
		"b0o/incline.nvim",
		event = "VeryLazy",
		opts = {
			window = {
				margin = { vertical = 0, horizontal = 1 },
				zindex = 10,
			},
			hide = {
				cursorline = "smart",
			},
			render = function(props)
				local filename = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(props.buf), ":t")
				if vim.bo[props.buf].modified then
					filename = "[+] " .. filename
				end

				local icon, hl = MiniIcons.get("file", filename)
				return { { icon, group = hl }, { " " }, { filename } }
			end,
		},
	},
	{
		"esmuellert/codediff.nvim",
		cmd = { "CodeDiff" },
		opts = {
			explorer = {
				width = 50,
				auto_open_on_cursor = true,
				view_mode = "tree",
				line_stats = { enabled = true },
			},
			diff = {
				compact = true,
				compact_context_lines = 8,
				compact_sync_folds = true,
			},
			keymaps = {
				view = {},
			},
		},
	},
}
