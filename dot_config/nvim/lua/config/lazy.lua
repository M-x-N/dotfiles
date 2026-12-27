local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
	vim.notify(
		"lazy.nvim introuvable : lance ~/.local/share/chezmoi/scripts/bootstrap.sh",
		vim.log.levels.ERROR
	)
	return
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
	spec = { { import = "plugins" } },
	lockfile = vim.fn.stdpath("config") .. "/lazy-lock.json",
	checker = { enabled = false },
	change_detection = { notify = false },
	performance = {
		rtp = {
			disabled_plugins = { "gzip", "tarPlugin", "tohtml", "tutor", "zipPlugin" },
		},
	},
})
