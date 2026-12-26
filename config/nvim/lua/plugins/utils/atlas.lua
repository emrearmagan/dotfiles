if vim.env.ATLAS_DEV == "1" then
	return dofile(vim.fn.expand("~/development/nvim/atlas/atlas.dev/atlas-dev.lua"))
end

local function repo_paths(roots)
	local paths = {}
	local function is_repo(dir)
		return vim.fn.isdirectory(dir .. "/.git") == 1
	end
	local function add(dir)
		local config = table.concat(vim.fn.readfile(dir .. "/.git/config"), "\n")
		local url = config:match('%[remote "origin"%][^%[]-url%s*=%s*(%S+)')
		local repo = url and (url:match("^%a[%w+.-]*://[^/]+/(.+)$") or url:match("^[^/:]+:(.+)$"))
		if repo then
			paths[repo:gsub("%.git$", "")] = dir
		end
	end
	for _, root in ipairs(roots) do
		root = vim.fn.expand(root)
		if is_repo(root) then
			add(root)
		else
			local function skip(dir)
				return not is_repo(root .. "/" .. dir)
			end
			for name, kind in vim.fs.dir(root, { depth = 5, skip = skip }) do
				if kind == "directory" and is_repo(root .. "/" .. name) then
					add(root .. "/" .. name)
				end
			end
		end
	end
	return paths
end

return {
	name = "atlas.nvim",
	dir = "/Users/emrearmagan/development/nvim/atlas/atlas.nvim",

	---@type AtlasConfig
	opts = {
		ui = {
			statusline = {
				enabled = true,
				show_hints = true,
			},
			picker = "auto",
		},
		buffer = {
			listed = false,
			notes = true,
		},
		keymaps = {
			pulls = {
				custom = {
					{
						key = "gP",
						desc = "Open pipelines",
						callback = function(context, done)
							local actions = require("atlas.pulls.actions")
							actions.run("open_pipelines", context, done)
						end,
					},
				},
			},
		},

		---@type AtlasPullsConfig
		pulls = {
			delete_notes = true, -- Delete local PR notes after approval or merge.
			default_merge_method = "merge", -- "merge" or "squash".
			default_delete_source_branch = true,
			git_transport = "https",

			diff = {
				open_cmd = "auto",
				layout = "inline",
				compact = true,
				review_panel = {
					hidden = false,
				},
				comment_display = "virtual_lines", -- "virtual_lines" or compact "virtual_text" hints.
				worktree = {
					dir = nil,
					link = {},
					on_create = nil,
				},
				lsp = {
					enabled = true,
				},
				explorer = {
					grouped = true, -- Group changed files by directory.
					hidden = false,
					commits = {
						hidden = false,
					},
					width = 40,
					initial_focus = "explorer",
					preview = true,
					focus_on_select = false,
					ignore = { ".git/**", ".jj/**" },
				},
			},

			repo_config = {
				paths = repo_paths({ "~/development" }),
			},

			---@type AtlasGitHubPullsConfig
			github = {
				views = {
					{
						name = "My PRs",
						key = "1",
						layout = "compact",
						search = "is:pr is:open author:@me -repo:emrearmagan/atlas.test sort:updated-desc",
					},
					{
						name = "Contributions",
						key = "2",
						layout = "compact",
						search = "is:pr is:open user:emrearmagan -author:@me -repo:emrearmagan/atlas.test sort:updated-desc",
					},
					{
						name = "My Repos",
						key = "3",
						layout = "grouped",
						search = "is:pr is:open user:emrearmagan -repo:emrearmagan/atlas.test sort:updated-desc",
					},
				},
				bookmarks = {
					key = "S",
					label = "Search",
					items = {
						["Neovim"] = {
							layout = "grouped",
							search = "is:pr repo:neovim/neovim is:open sort:updated-desc",
						},
						["My merged PRs"] = "is:pr is:merged author:@me -repo:emrearmagan/atlas.test sort:updated-desc",
						["My declined PRs"] = "is:pr is:closed -is:merged author:@me -repo:emrearmagan/atlas.test sort:updated-desc",
					},
				},
			},

			---@type AtlasGitLabPullsConfig
			gitlab = {
				views = {
					{
						name = "My MRs",
						key = "1",
						layout = "compact",
						scope = "created_by_me",
					},
					{
						name = "Review Requested",
						key = "2",
						layout = "compact",
						scope = "reviews_for_me",
						review_states = { "UNREVIEWED", "REVIEW_STARTED" },
					},
				},
				bookmarks = {
					key = "S",
					label = "Search",
					items = {
						["Assigned"] = { scope = "assigned_to_me" },
						["Waiting for review"] = {
							scope = "reviews_for_me",
							review_states = { "UNREVIEWED", "REVIEW_STARTED" },
						},
						["Reviewed"] = {
							scope = "reviews_for_me",
							review_states = { "REVIEWED", "REQUESTED_CHANGES", "APPROVED" },
						},
					},
				},
			},

			custom_actions = {
				{
					id = "checkout_worktree",
					label = "Checkout (Worktrunk)",

					---@param _ PullRequest
					---@param ctx AtlasPullsCustomActionContext
					---@param done fun(ok: boolean|nil, message: string|nil)
					run = function(_, ctx, done)
						if not ctx.repo_path then
							done(false, "No repo path")
							return
						end

						local branch = tostring(ctx.pr.source.branch or "")
						if branch == "" then
							done(false, "No source branch")
							return
						end
						local command = { "wt", "open", branch }

						local function write(_, data)
							if data then
								ctx.write(data)
							end
						end

						ctx.write("wt open\n")

						vim.system(command, {
							cwd = ctx.repo_path,
							stdout = write,
							stderr = write,
						}, function(result)
							if result.code ~= 0 then
								done(false, "wt open failed (exit " .. result.code .. ")")
								return
							end

							done(true, "Worktree ready for " .. branch)
						end)
					end,
				},
				{
					id = "code_review_worktree",
					label = "Code Review",

					---@param _ PullRequest
					---@param ctx AtlasPullsCustomActionContext
					---@param done fun(ok: boolean|nil, message: string|nil)
					run = function(_, ctx, done)
						if not ctx.repo_path then
							done(false, "No repo path")
							return
						end

						local branch = tostring(ctx.pr.source.branch or "")
						if branch == "" then
							done(false, "No source branch")
							return
						end
						local target = tostring((ctx.pr.link or {}).html or "")
						local base = tostring((ctx.pr.destination or {}).branch or "")
						local command = { "wt", "review", branch }
						if target ~= "" then
							table.insert(command, "--target=" .. target)
						end
						if base ~= "" then
							table.insert(command, "--base=" .. base)
						end

						local function write(_, data)
							if data then
								ctx.write(data)
							end
						end

						ctx.write("wt review\n")

						vim.system(command, {
							cwd = ctx.repo_path,
							stdout = write,
							stderr = write,
						}, function(result)
							if result.code ~= 0 then
								done(false, "wt review failed (exit " .. result.code .. ")")
								return
							end

							done(true, "Code review started for " .. branch)
						end)
					end,
				},
			},
		},

		---@type AtlasIssuesConfig
		issues = {
			max_results = 100,
			with_relationships = true,

			---@type AtlasGitHubIssuesConfig
			github = {
				views = {
					{
						name = "Assigned",
						key = "1",
						layout = "compact",
						search = "is:issue is:open assignee:@me -repo:emrearmagan/atlas.test sort:updated-desc",
					},
					{
						name = "Created",
						key = "2",
						layout = "compact",
						search = "is:issue is:open author:@me -repo:emrearmagan/atlas.test sort:updated-desc",
					},
					{
						name = "My Repos",
						key = "3",
						layout = "compact",
						search = "is:issue is:open user:emrearmagan -repo:emrearmagan/atlas.test sort:updated-desc",
					},
				},
				bookmarks = {
					key = "S",
					label = "Search",
					items = {
						["Neovim"] = "is:issue is:open repo:neovim/neovim sort:updated-desc",
						["Neovim bugs"] = "is:issue is:open repo:neovim/neovim label:bug sort:reactions-desc",
						["Mentioned"] = "is:issue is:open mentions:@me -repo:emrearmagan/atlas.test sort:updated-desc",
					},
				},
			},

			---@type AtlasGitLabIssuesConfig
			gitlab = {
				views = {
					{
						name = "Assigned",
						key = "1",
						layout = "compact",
						scope = "assigned_to_me",
					},
					{
						name = "Created",
						key = "2",
						layout = "compact",
						scope = "created_by_me",
					},
				},
				bookmarks = {
					key = "S",
					label = "Search",
					items = {
						["My closed issues"] = { scope = "created_by_me", state = "closed" },
					},
				},
			},
		},

		providers = {
			github = {
				cache_ttl = 3000,
			},
			gitlab = {
				base_url = "https://gitlab.com",
				token = vim.env.GITLAB_TOKEN,
				cache_ttl = 300,
			},
		},
	},
}
