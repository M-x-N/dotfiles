vim.api.nvim_create_user_command("ToggleFormatter", function()
	require("utils.editor").toggle_formatter()
end, { desc = "Toggle formatter for current buffer" })

vim.api.nvim_create_user_command("CopyMessages", function()
	local messages = vim.fn.execute("messages")
	vim.fn.setreg("+", messages)
	vim.notify("Neovim messages copied to the system clipboard", vim.log.levels.INFO)
end, { desc = "Copy Neovim messages to the system clipboard" })

vim.api.nvim_create_user_command("Review", function(opts)
	local review = require("review")
	local args = opts.fargs
	if #args == 0 then
		review.start({ "HEAD" })
	elseif #args == 1 and args[1] == "--pick" then
		review.pick()
	else
		review.start(args)
	end
end, {
	nargs = "*",
	desc = "Revue interactive des commits",
	complete = function(arg_lead)
		local completions = {}
		if vim.startswith("--pick", arg_lead) then
			table.insert(completions, "--pick")
		end
		local res = vim.system({ "git", "log", "--format=%h", "-n", "50" }, { text = true }):wait()
		if res.code == 0 then
			for _, sha in ipairs(vim.split(res.stdout or "", "\n", { trimempty = true })) do
				if vim.startswith(sha, arg_lead) then
					table.insert(completions, sha)
				end
			end
		end
		return completions
	end,
})

vim.api.nvim_create_user_command("Theme", function(opts)
	local theme = require("theme")
	if #opts.fargs == 0 then
		theme.picker()
	else
		theme.switch(opts.fargs[1])
	end
end, {
	nargs = "?",
	desc = "Changer de thème (Ghostty, Herdr, Neovim)",
	complete = function(arg_lead)
		local completions = {}
		for _, name in ipairs(require("theme").names()) do
			if vim.startswith(name, arg_lead) then
				table.insert(completions, name)
			end
		end
		return completions
	end,
})
