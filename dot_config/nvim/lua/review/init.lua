---@class review
local M = {}

local diff = require("review.diff")
local ui = require("review.ui")

local state = nil

local function notify(msg, level)
	vim.notify(msg, level or vim.log.levels.INFO, { title = "Review" })
end

local function is_active()
	return state ~= nil and state.ui ~= nil and state.ui.is_open()
end

local function current_commit()
	return state.commits[state.commit_idx]
end

local function current_hunk()
	return state.hunks[state.hunk_idx]
end

local function plural(n, word)
	return ("%d %s%s"):format(n, word, n > 1 and "s" or "")
end

local function write_refusals(s)
	local lines = {}
	local meta = s.meta
	local count = meta.commit_count == 1 and "1 commit" or (meta.commit_count .. " commits")
	table.insert(lines, ("# Revue — %s — %s — %s"):format(meta.date, meta.branch, count))

	local last_commit, last_path
	for _, refusal in ipairs(s.refusals) do
		if refusal.commit_sha ~= last_commit then
			table.insert(lines, "")
			table.insert(lines, ("## %s — %s"):format(refusal.commit_short, refusal.subject))
			last_commit = refusal.commit_sha
			last_path = nil
		end
		if refusal.path ~= last_path then
			table.insert(lines, "")
			table.insert(lines, ("### %s"):format(refusal.path))
			last_path = refusal.path
		end
		local line = ("- refus l%d à l%d"):format(refusal.from, refusal.to)
		if refusal.comment ~= "" then
			line = line .. " : " .. refusal.comment
		end
		table.insert(lines, line)
	end

	vim.fn.mkdir(vim.fs.dirname(s.refus_file), "p")
	local ok = vim.fn.writefile(lines, s.refus_file)
	if ok ~= 0 then
		return nil, "writefile a échoué (" .. ok .. ")"
	end
	return true
end

local function build_view()
	local s = state
	local commit = current_commit()
	local hunk = current_hunk()
	local title = ("Revue · %d/%d %s · %d/%d · %s l.%d–%d"):format(
		s.commit_idx,
		#s.commits,
		commit.short,
		s.hunk_idx,
		#s.hunks,
		hunk.path,
		hunk.range.from,
		hunk.range.to
	)
	return ui.render_hunk(hunk, title)
end

local function finish(aborted)
	local s = state
	if not s then
		return
	end
	state = nil
	if s.ui then
		s.ui.close()
	end

	local refused = #s.refusals
	local status = aborted and "interrompue" or "terminée"
	local msg
	if refused > 0 then
		msg = ("Revue %s : %s, %d refus → .review/refus.md"):format(
			status,
			plural(s.accepted, "validé"),
			refused
		)
	else
		msg = ("Revue %s : %s, aucun refus"):format(status, plural(s.accepted, "validé"))
	end
	notify(msg)
end

local function advance()
	local s = state
	if not s then
		return
	end
	s.hunk_idx = s.hunk_idx + 1
	if s.hunk_idx <= #s.hunks then
		s.ui.render(build_view())
		return
	end

	local next_idx, hunks
	for i = s.commit_idx + 1, #s.commits do
		local hs, err = diff.commit_hunks(s.root, s.commits[i].sha)
		if not hs then
			notify("Review : " .. tostring(err), vim.log.levels.ERROR)
			finish(true)
			return
		end
		if #hs > 0 then
			next_idx, hunks = i, hs
			break
		end
	end
	if not next_idx then
		finish(false)
		return
	end

	s.commit_idx = next_idx
	s.hunks = hunks
	s.hunk_idx = 1
	if #s.commits > 1 then
		local commit = s.commits[next_idx]
		notify(("Commit %d/%d — %s %s"):format(next_idx, #s.commits, commit.short, commit.subject))
	end
	s.ui.render(build_view())
end

local function accept_hunk()
	if not is_active() then
		return
	end
	state.accepted = state.accepted + 1
	advance()
end

local function refuse_hunk()
	if not is_active() then
		return
	end
	local s = state
	local commit = current_commit()
	local hunk = current_hunk()
	local prompt = ("Refus %s l.%d–%d — commentaire (optionnel) : "):format(hunk.path, hunk.range.from, hunk.range.to)
	vim.ui.input({ prompt = prompt }, function(input)
		if state ~= s or not is_active() then
			return
		end
		if input == nil then
			return
		end
		table.insert(s.refusals, {
			commit_sha = commit.sha,
			commit_short = commit.short,
			subject = commit.subject,
			path = hunk.path,
			from = hunk.range.from,
			to = hunk.range.to,
			comment = vim.trim(input),
		})
		local ok, err = write_refusals(s)
		if not ok then
			notify("Impossible d'écrire " .. s.refus_file .. " : " .. tostring(err), vim.log.levels.ERROR)
		end
		advance()
	end)
end

--- Start an interactive review for one or more commit specs.
---@param specs string[]
function M.start(specs)
	if is_active() then
		notify("Une revue est déjà en cours — appuie sur q pour la quitter", vim.log.levels.WARN)
		return
	end
	state = nil

	local root, err = diff.root()
	if not root then
		notify("Review : " .. (err or "dépôt git introuvable"), vim.log.levels.ERROR)
		return
	end

	local commits, cerr = diff.resolve_commits(specs or { "HEAD" }, root)
	if not commits then
		notify("Review : " .. tostring(cerr), vim.log.levels.ERROR)
		return
	end
	if #commits == 0 then
		notify("Aucun commit à relire", vim.log.levels.WARN)
		return
	end

	local first_idx, hunks
	for i = 1, #commits do
		local hs, herr = diff.commit_hunks(root, commits[i].sha)
		if not hs then
			notify("Review : " .. tostring(herr), vim.log.levels.ERROR)
			return
		end
		if #hs > 0 then
			first_idx, hunks = i, hs
			break
		end
	end
	if not first_idx then
		notify("Aucune modification à relire dans les commits sélectionnés", vim.log.levels.WARN)
		return
	end

	local refus_file = root .. "/.review/refus.md"
	vim.uv.fs_unlink(refus_file)
	diff.ensure_excluded(root)

	state = {
		root = root,
		commits = commits,
		commit_idx = first_idx,
		hunks = hunks,
		hunk_idx = 1,
		refusals = {},
		accepted = 0,
		refus_file = refus_file,
		meta = {
			date = os.date("%Y-%m-%d %H:%M"),
			branch = diff.branch(root),
			commit_count = #commits,
		},
	}
	state.ui = ui.open({
		on_accept = accept_hunk,
		on_refuse = refuse_hunk,
		on_quit = function()
			finish(true)
		end,
	})
	state.ui.render(build_view())
end

--- Pick one or several commits with Snacks and start the review.
function M.pick()
	local Snacks = require("snacks")
	Snacks.picker.git_log({
		confirm = function(picker, item)
			local selected = picker and picker:selected({ fallback = true }) or {}
			if picker then
				picker:close()
			end
			local shas = {}
			for _, entry in ipairs(selected) do
				local sha = entry and (entry.commit or (entry.item and entry.item.commit))
				if sha then
					table.insert(shas, sha)
				end
			end
			if #shas == 0 and item and item.commit then
				table.insert(shas, item.commit)
			end
			if #shas == 0 then
				return
			end
			vim.schedule(function()
				M.start(shas)
			end)
		end,
	})
end

return M
