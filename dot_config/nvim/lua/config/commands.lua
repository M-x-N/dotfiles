vim.api.nvim_create_user_command("ToggleFormatter", function()
	require("utils.editor").toggle_formatter()
end, { desc = "Toggle formatter for current buffer" })

vim.api.nvim_create_user_command("CopyMessages", function()
	local messages = vim.fn.execute("messages")
	vim.fn.setreg("+", messages)
	vim.notify("Neovim messages copied to the system clipboard", vim.log.levels.INFO)
end, { desc = "Copy Neovim messages to the system clipboard" })
