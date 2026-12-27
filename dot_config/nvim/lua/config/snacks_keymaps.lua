local map = require("utils.keymap").map

local function picker(method, opts)
	return function()
		require("snacks").picker[method](opts)
	end
end

map({
	{ "<leader>cl", picker("lsp_config"), desc = "LSP info" },
	{
		"<leader>cR",
		function()
			require("snacks").rename.rename_file()
		end,
		desc = "Rename file",
	},
	{
		"<leader>$",
		function()
			require("review").pick()
		end,
		desc = "Review commits (picker)",
	},
	{
		"<leader>?",
		function()
			require("snacks").picker.keymaps({ global = true, ["local"] = true, plugs = false })
		end,
		desc = "Cheat sheet (keymaps)",
	},
	{
		"<leader>th",
		function()
			require("theme").picker()
		end,
		desc = "Theme picker",
	},
	{ "<leader>f", picker("files"), desc = "Find files" },
	{ "<leader><leader>", picker("files"), desc = "Find files" },
	{ "<leader>/", picker("grep"), desc = "Live grep" },
	{
		"\\\\",
		function()
			require("snacks").picker.buffers({
				confirm = function(picker, item)
					picker:close()
					if not item then
						return
					end
					-- Jump to the window already showing the buffer, if any.
					vim.schedule(function()
						for _, tab in ipairs(vim.api.nvim_list_tabpages()) do
							for _, win in ipairs(vim.api.nvim_tabpage_list_wins(tab)) do
								if vim.api.nvim_win_get_buf(win) == item.buf then
									vim.api.nvim_set_current_tabpage(tab)
									vim.api.nvim_set_current_win(win)
									return
								end
							end
						end
						vim.api.nvim_set_current_buf(item.buf)
					end)
				end,
			})
		end,
		desc = "List buffers",
	},
	{ "<leader>sf", picker("diagnostics"), desc = "Diagnostics" },
	{ "<leader>c", picker("lsp_incoming_calls"), desc = "LSP incoming calls" },
	{ "<leader>n", picker("notifications"), desc = "Notifications" },
	{
		"<leader>g",
		function()
			require("utils.lazygit").open()
		end,
		desc = "Lazygit",
	},
	{ "<leader>h", picker("git_diff"), desc = "Git diff (hunks)" },
	{
		"]]",
		function()
			require("snacks").words.jump(vim.v.count1)
		end,
		desc = "Next reference",
		mode = { "n", "t" },
	},
	{
		"[[",
		function()
			require("snacks").words.jump(-vim.v.count1)
		end,
		desc = "Previous reference",
		mode = { "n", "t" },
	},
})
