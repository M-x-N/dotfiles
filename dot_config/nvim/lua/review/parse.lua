--- Analyse d'un diff unifié Git en hunks.
local M = {}

--- Unquote a git quoted path.
---@param path string
---@return string
local function unquote(path)
	if path:sub(1, 1) ~= '"' or path:sub(-1) ~= '"' then
		return path
	end
	local body = path:sub(2, -2)
	body = body:gsub("\\(%d%d%d)", function(oct)
		return string.char(tonumber(oct, 8))
	end)
	body = body:gsub("\\(.)", "%1")
	return body
end

---@param path string|nil
---@param prefix string
---@return string|nil
local function strip_side(path, prefix)
	if not path then
		return nil
	end
	path = unquote(path)
	if path == "/dev/null" then
		return nil
	end
	if vim.startswith(path, prefix) then
		return path:sub(#prefix + 1)
	end
	return path
end

--- Parse a unified diff into a flat list of hunks.
---@param text string
---@return table[]
function M.parse_diff(text)
	local hunks = {}
	local file, hunk
	local changed_min, changed_max

	local function finish_hunk()
		if not hunk then
			return
		end
		local from, to
		if hunk.new_count == 0 then
			if hunk.old_count > 0 then
				from, to = hunk.old_start, hunk.old_start + hunk.old_count - 1
			else
				from, to = hunk.new_start, hunk.new_start
			end
		else
			local last_new = hunk.new_start + hunk.new_count - 1
			from = changed_min or hunk.new_start
			to = changed_max or last_new
			from = math.max(hunk.new_start, math.min(from, last_new))
			to = math.max(hunk.new_start, math.min(to, last_new))
		end
		if from > to then
			from, to = to, from
		end
		hunk.range = { from = from, to = to }
		hunk._old, hunk._new = nil, nil
		if file then
			hunk.path = file.new_path or file.old_path or file.rename_to or file.rename_from
			hunk.status = file.status
			hunk.old_path = file.old_path or file.rename_from
			if hunk.path then
				table.insert(hunks, hunk)
			end
		end
		hunk = nil
		changed_min, changed_max = nil, nil
	end

	for _, line in ipairs(vim.split(text, "\n", { plain = true })) do
		if vim.startswith(line, "diff --git ") then
			finish_hunk()
			file = { hunks = {}, status = "modified" }
		elseif file then
			if not hunk and vim.startswith(line, "new file mode ") then
				file.status = "added"
			elseif not hunk and vim.startswith(line, "deleted file mode ") then
				file.status = "deleted"
			elseif not hunk and vim.startswith(line, "rename from ") then
				file.rename_from = unquote(line:sub(13))
				file.status = "renamed"
			elseif not hunk and vim.startswith(line, "rename to ") then
				file.rename_to = unquote(line:sub(11))
			elseif not hunk and vim.startswith(line, "--- ") then
				file.old_path = strip_side(line:sub(5), "a/")
			elseif not hunk and vim.startswith(line, "+++ ") then
				file.new_path = strip_side(line:sub(5), "b/")
			elseif vim.startswith(line, "@@ ") then
				finish_hunk()
				local old_start, old_count, new_start, new_count = line:match("^@@ %-(%d+),?(%d*) %+(%d+),?(%d*) @@")
				if old_start then
					hunk = {
						header = line,
						old_start = tonumber(old_start),
						old_count = old_count ~= "" and tonumber(old_count) or 1,
						new_start = tonumber(new_start),
						new_count = new_count ~= "" and tonumber(new_count) or 1,
						lines = {},
						_old = tonumber(old_start),
						_new = tonumber(new_start),
					}
					changed_min, changed_max = nil, nil
				end
			elseif hunk then
				local prefix = line:sub(1, 1)
				local content = line:sub(2)
				if prefix == "+" then
					local lnum = hunk._new
					table.insert(hunk.lines, { kind = "add", text = content, new_lnum = lnum })
					hunk._new = lnum + 1
					changed_min = changed_min and math.min(changed_min, lnum) or lnum
					changed_max = changed_max and math.max(changed_max, lnum) or lnum
				elseif prefix == "-" then
					local new_pos = hunk._new
					table.insert(hunk.lines, { kind = "del", text = content, old_lnum = hunk._old })
					hunk._old = hunk._old + 1
					changed_min = changed_min and math.min(changed_min, new_pos) or new_pos
					changed_max = changed_max and math.max(changed_max, new_pos) or new_pos
				elseif prefix == " " then
					table.insert(hunk.lines, {
						kind = "context",
						text = content,
						old_lnum = hunk._old,
						new_lnum = hunk._new,
					})
					hunk._old = hunk._old + 1
					hunk._new = hunk._new + 1
				end
			end
		end
	end
	finish_hunk()

	return hunks
end

return M
