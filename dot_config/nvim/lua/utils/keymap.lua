local M = {}

---@param entries table[]
function M.map(entries)
	for _, entry in ipairs(entries) do
		local opts = {
			desc = entry.desc,
			silent = entry.silent ~= false,
			noremap = entry.noremap ~= false,
			expr = entry.expr,
			nowait = entry.nowait,
			buffer = entry.buffer,
		}
		vim.keymap.set(entry.mode or "n", entry[1], entry[2], opts)
	end
end

return M
