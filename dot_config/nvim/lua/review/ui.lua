---@class review.ui
local M = {}

local ns = vim.api.nvim_create_namespace("craftzdog_review")

local function define_highlights()
	vim.api.nvim_set_hl(0, "ReviewHeader", { link = "Title", default = true })
	vim.api.nvim_set_hl(0, "ReviewAdded", { link = "DiffAdd", default = true })
	vim.api.nvim_set_hl(0, "ReviewDeleted", { link = "DiffDelete", default = true })
end

define_highlights()

--- Build the buffer content for a hunk.
---@param hunk table
---@param title string
---@return table
function M.render_hunk(hunk, title)
	local lines = {}
	local highlights = {}
	local first_change

	table.insert(lines, ("%s  %s"):format(hunk.path, hunk.header))
	table.insert(highlights, { line = 1, group = "ReviewHeader" })

	for _, item in ipairs(hunk.lines) do
		local num, sign, group
		if item.kind == "add" then
			num, sign, group = tostring(item.new_lnum), "+", "ReviewAdded"
		elseif item.kind == "del" then
			num, sign, group = "", "-", "ReviewDeleted"
		else
			num, sign = tostring(item.new_lnum), " "
		end
		table.insert(lines, ("%4s %s %s"):format(num, sign, item.text))
		if group then
			table.insert(highlights, { line = #lines, group = group })
			first_change = first_change or #lines
		end
	end

	return {
		title = title,
		lines = lines,
		highlights = highlights,
		cursor_line = first_change or 1,
	}
end

--- Open the review floating window.
---@param opts { on_accept?: fun(), on_refuse?: fun(), on_quit?: fun() }
---@return { render: fun(view: table), close: fun(), is_open: fun(): boolean }
function M.open(opts)
	local buf = vim.api.nvim_create_buf(false, true)
	vim.bo[buf].bufhidden = "wipe"
	vim.bo[buf].swapfile = false
	vim.bo[buf].filetype = "review"
	vim.bo[buf].modifiable = false

	local width = math.min(math.max(math.floor(vim.o.columns * 0.9), 30), 180)
	local height = math.min(math.max(math.floor(vim.o.lines * 0.85), 8), 60)
	local col = math.max(math.floor((vim.o.columns - width) / 2), 0)
	local row = math.max(math.floor((vim.o.lines - height) / 2) - 1, 0)

	local win = vim.api.nvim_open_win(buf, true, {
		relative = "editor",
		width = width,
		height = height,
		row = row,
		col = col,
		border = "rounded",
		style = "minimal",
		title = { { " Revue ", "Title" } },
		title_pos = "center",
		footer = { { " y valider · n refuser · q quitter ", "Comment" } },
		footer_pos = "center",
	})

	local wo = vim.wo[win]
	wo.number = false
	wo.relativenumber = false
	wo.signcolumn = "no"
	wo.foldcolumn = "0"
	wo.statuscolumn = ""
	wo.cursorline = false
	wo.wrap = false
	wo.winblend = 0
	wo.list = false
	wo.spell = false
	wo.conceallevel = 0
	wo.scrolloff = 2
	wo.winbar = ""
	wo.fillchars = "eob: "

	local function map(lhs, fn, desc)
		vim.keymap.set("n", lhs, fn, { buffer = buf, silent = true, nowait = true, desc = desc })
	end

	map("y", function()
		if opts.on_accept then
			opts.on_accept()
		end
	end, "Valider le hunk")
	map("n", function()
		if opts.on_refuse then
			opts.on_refuse()
		end
	end, "Refuser le hunk")
	local function quit()
		if opts.on_quit then
			opts.on_quit()
		end
	end
	map("q", quit, "Quitter la revue")
	map("<Esc>", quit, "Quitter la revue")

	local closed = false

	local function render(view)
		if closed or not vim.api.nvim_buf_is_valid(buf) then
			return
		end
		vim.bo[buf].modifiable = true
		vim.api.nvim_buf_set_lines(buf, 0, -1, false, view.lines)
		vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
		for _, hl in ipairs(view.highlights or {}) do
			vim.api.nvim_buf_set_extmark(buf, ns, hl.line - 1, 0, {
				line_hl_group = hl.group,
				priority = 100,
			})
		end
		vim.bo[buf].modifiable = false

		vim.api.nvim_win_set_config(win, {
			title = { { " " .. view.title .. " ", "Title" } },
			title_pos = "center",
			footer = { { " y valider · n refuser · q quitter ", "Comment" } },
			footer_pos = "center",
		})

		local line = math.min(math.max(view.cursor_line or 1, 1), math.max(#view.lines, 1))
		vim.api.nvim_win_set_cursor(win, { line, 0 })
	end

	local function close()
		if closed then
			return
		end
		closed = true
		if win and vim.api.nvim_win_is_valid(win) then
			vim.api.nvim_win_close(win, true)
		end
		if vim.api.nvim_buf_is_valid(buf) then
			vim.api.nvim_buf_delete(buf, { force = true })
		end
	end

	local function is_open()
		return not closed and win ~= nil and vim.api.nvim_win_is_valid(win)
	end

	return { render = render, close = close, is_open = is_open, win = win, buf = buf }
end

return M
