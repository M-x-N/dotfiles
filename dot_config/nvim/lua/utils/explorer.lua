--- Explorateur Oil en panneau latéral façon IDE.
local M = {}

local function is_sidebar(win)
	return win ~= nil and vim.api.nvim_win_is_valid(win) and vim.w[win].oil_sidebar == true
end

local function normal_wins(tab)
	local wins = {}
	for _, win in ipairs(vim.api.nvim_tabpage_list_wins(tab or 0)) do
		if vim.api.nvim_win_get_config(win).relative == "" then
			table.insert(wins, win)
		end
	end
	return wins
end

---@param tab? integer
---@return integer|nil
function M.find_sidebar(tab)
	for _, win in ipairs(normal_wins(tab)) do
		if is_sidebar(win) then
			return win
		end
	end
end

---@param sidebar integer
---@return integer|nil
local function find_main_win(sidebar)
	local tab = vim.api.nvim_win_get_tabpage(sidebar)
	local cur = vim.api.nvim_get_current_win()
	local function usable(win)
		return win ~= nil
			and win ~= sidebar
			and vim.api.nvim_win_is_valid(win)
			and vim.api.nvim_win_get_tabpage(win) == tab
			and vim.api.nvim_win_get_config(win).relative == ""
			and not is_sidebar(win)
	end
	if usable(cur) then
		return cur
	end
	local alt = vim.fn.win_getid(vim.fn.winnr("#"))
	if usable(alt) then
		return alt
	end
	for _, win in ipairs(vim.api.nvim_tabpage_list_wins(tab)) do
		if usable(win) then
			return win
		end
	end
	return nil
end

---@param bufnr integer
---@param sidebar integer
local function open_in_main(bufnr, sidebar)
	local main = find_main_win(sidebar)
	if main then
		vim.api.nvim_set_current_win(main)
	else
		vim.cmd("rightbelow vsplit")
	end
	vim.api.nvim_set_current_buf(bufnr)
end

local function select_entry()
	local sidebar = vim.api.nvim_get_current_win()
	local oil = require("oil")
	local entry = oil.get_cursor_entry()
	if not entry then
		return
	end
	if require("oil.util").is_directory(entry) then
		require("oil.actions").select.callback()
		return
	end
	oil.select({
		handle_buffer_callback = function(bufnr)
			open_in_main(bufnr, sidebar)
		end,
	})
end

---@param win? integer
function M.close(win)
	local sidebar = win and is_sidebar(win) and win or M.find_sidebar()
	if not is_sidebar(sidebar) then
		return
	end
	local main = find_main_win(sidebar)
	if main and vim.api.nvim_get_current_win() == sidebar then
		vim.api.nvim_set_current_win(main)
	end
	local tab = vim.api.nvim_win_get_tabpage(sidebar)
	if #normal_wins(tab) > 1 then
		vim.api.nvim_win_close(sidebar, true)
	end
end

function M.open()
	local existing = M.find_sidebar()
	if existing then
		vim.api.nvim_set_current_win(existing)
		return existing
	end

	if vim.api.nvim_win_get_config(0).relative ~= "" then
		for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
			if vim.api.nvim_win_get_config(win).relative == "" then
				vim.api.nvim_set_current_win(win)
				break
			end
		end
	end

	local width = math.max(24, math.min(36, math.floor(vim.o.columns * 0.22)))
	vim.cmd("topleft vsplit")
	local win = vim.api.nvim_get_current_win()
	vim.w[win].oil_sidebar = true
	vim.api.nvim_win_set_width(win, width)
	local wo = vim.wo[win]
	wo.winfixwidth = true
	wo.number = false
	wo.relativenumber = false
	wo.signcolumn = "no"
	wo.foldcolumn = "0"
	wo.statuscolumn = ""
	wo.wrap = false
	wo.list = false
	wo.spell = false
	wo.cursorline = true

	require("oil").open(vim.fn.getcwd())
	return win
end

function M.toggle()
	local sidebar = M.find_sidebar()
	if sidebar then
		M.close(sidebar)
	else
		M.open()
	end
end

function M.setup()
	local group = vim.api.nvim_create_augroup("OilSidebar", { clear = true })
	vim.api.nvim_create_autocmd("FileType", {
		pattern = "oil",
		group = group,
		callback = function(args)
			local win = vim.api.nvim_get_current_win()
			if vim.w[win].oil_sidebar ~= true then
				return
			end
			vim.keymap.set("n", "<CR>", select_entry, {
				buffer = args.buf,
				nowait = true,
				silent = true,
				desc = "Oil: ouvrir dans la fenêtre principale",
			})
			vim.keymap.set("n", "q", function()
				M.close(win)
			end, {
				buffer = args.buf,
				nowait = true,
				silent = true,
				desc = "Fermer l'explorateur",
			})
		end,
	})
end

return M
