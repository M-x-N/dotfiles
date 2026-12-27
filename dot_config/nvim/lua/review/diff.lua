---@class review.diff
local parse = require("review.parse")

local M = {}

--- Run a git command, optionally from a repository root.
---@param root string|nil
---@param args string[]
---@return string|nil, string|nil
local function git(root, args)
	local cmd = { "git" }
	if root then
		vim.list_extend(cmd, { "-C", root })
	end
	vim.list_extend(cmd, { "-c", "core.quotepath=false", "--no-pager" })
	vim.list_extend(cmd, args)
	local res = vim.system(cmd, { text = true }):wait()
	if res.code ~= 0 then
		return nil, vim.trim(res.stderr or "")
	end
	return res.stdout or ""
end

--- Find the root of the current git repository.
---@return string|nil, string|nil
function M.root()
	local out, err = git(nil, { "rev-parse", "--show-toplevel" })
	if not out then
		return nil, err ~= "" and err or "dépôt git introuvable"
	end
	local root = vim.trim(out)
	if root == "" then
		return nil, "dépôt git introuvable"
	end
	return root, nil
end

--- Current branch name, or "HEAD" when detached.
---@param root string
---@return string
function M.branch(root)
	local out = git(root, { "rev-parse", "--abbrev-ref", "HEAD" })
	if not out then
		return "HEAD"
	end
	local branch = vim.trim(out)
	return branch ~= "" and branch or "HEAD"
end

--- Resolve commit specs (sha, range or several of them) into a chronological list.
---@param specs string[]
---@param root string
---@return table[]|nil, string|nil
function M.resolve_commits(specs, root)
	local shas, seen = {}, {}
	for _, spec in ipairs(specs) do
		if spec:sub(1, 1) == "-" then
			return nil, "option inconnue : " .. spec
		end
		local list
		if spec:find("%.%.") then
			local out, err = git(root, { "rev-list", "--reverse", "--topo-order", spec })
			if not out then
				return nil, ("plage invalide : %s (%s)"):format(spec, err)
			end
			list = vim.split(out, "\n", { trimempty = true })
		else
			local out, err = git(root, { "rev-parse", "--verify", spec .. "^{commit}" })
			if not out then
				return nil, ("commit introuvable : %s (%s)"):format(spec, err)
			end
			list = { vim.trim(out) }
		end
		for _, sha in ipairs(list) do
			if sha ~= "" and not seen[sha] then
				seen[sha] = true
				table.insert(shas, sha)
			end
		end
	end

	local commits = {}
	for _, sha in ipairs(shas) do
		local out, err = git(root, { "show", "-s", "--format=%H%x1f%h%x1f%ct%x1f%s", sha })
		if not out then
			return nil, err
		end
		local fields = vim.split(out:gsub("\n$", ""), "\x1f", { plain = true })
		if #fields >= 4 then
			table.insert(commits, {
				sha = fields[1],
				short = fields[2],
				time = tonumber(fields[3]) or 0,
				subject = fields[4],
			})
		end
	end

	table.sort(commits, function(a, b)
		if a.time ~= b.time then
			return a.time < b.time
		end
		return a.sha < b.sha
	end)

	return commits, nil
end

--- Hash of the empty tree for this repository.
---@param root string
---@return string|nil
local function empty_tree(root)
	local out = git(root, { "hash-object", "-t", "tree", "/dev/null" })
	if not out then
		return nil
	end
	local hash = vim.trim(out)
	return hash ~= "" and hash or nil
end

--- Flat list of hunks introduced by a commit.
---@param root string
---@param sha string
---@return table[]|nil, string|nil
function M.commit_hunks(root, sha)
	local out, err = git(root, { "rev-list", "--parents", "-n", "1", sha })
	if not out then
		return nil, err ~= "" and err or ("commit introuvable : " .. sha)
	end
	local parents = vim.split(vim.trim(out), " ", { trimempty = true })
	local base = parents[2]
	if not base then
		base = empty_tree(root)
		if not base then
			return nil, "impossible de calculer l'arbre vide"
		end
	end

	local diff_out, derr = git(root, {
		"diff",
		"--no-color",
		"--no-ext-diff",
		"--unified=3",
		"--find-renames",
		"--src-prefix=a/",
		"--dst-prefix=b/",
		base,
		sha,
		"--",
	})
	if not diff_out then
		return nil, derr
	end
	return parse.parse_diff(diff_out)
end

--- Make sure `.review/` is ignored locally by the repository.
---@param root string
---@return boolean
function M.ensure_excluded(root)
	local out = git(root, { "rev-parse", "--git-path", "info/exclude" })
	if not out then
		return false
	end
	local path = vim.trim(out)
	if path == "" then
		return false
	end
	if path:sub(1, 1) ~= "/" then
		path = root .. "/" .. path
	end

	local lines = {}
	if vim.uv.fs_stat(path) then
		lines = vim.fn.readfile(path)
	end
	for _, line in ipairs(lines) do
		local trimmed = vim.trim(line)
		if trimmed == ".review/" or trimmed == ".review" then
			return true
		end
	end

	table.insert(lines, ".review/")
	vim.fn.mkdir(vim.fs.dirname(path), "p")
	return vim.fn.writefile(lines, path) == 0
end

M.parse_diff = parse.parse_diff

return M
