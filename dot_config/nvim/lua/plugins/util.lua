return {
	{
		"stevearc/oil.nvim",
		lazy = false,
		opts = {
			columns = { "icon" },
			keymaps = {
				["h"] = { "actions.parent", mode = "n" },
				["q"] = { "actions.close", mode = "n" },
			},
			view_options = {
				show_hidden = true,
			},
			float = {
				border = "rounded",
				win_options = { winblend = 0 },
				max_width = 200,
			},
			preview_win = {
				update_on_cursor_moved = true,
			},
			lsp_file_methods = {
				enabled = true,
				timeout_ms = 1000,
				autosave_changes = true,
			},
		},
		config = function(_, opts)
			require("oil").setup(opts)
			require("utils.explorer").setup()
		end,
	},
	{
		"zbirenbaum/copilot.lua",
		event = "InsertEnter",
		opts = {
			suggestion = {
				auto_trigger = true,
				keymap = {
					accept = "<C-l>",
					accept_word = "<M-l>",
					accept_line = "<M-S-l>",
					next = "<M-]>",
					prev = "<M-[>",
					dismiss = "<C-]>",
				},
			},
			filetypes = {
				markdown = true,
				help = true,
			},
		},
	},
}
