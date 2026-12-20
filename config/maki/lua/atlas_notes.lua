local NOTE_TYPE = { type = "string", enum = { "issue", "suggestion", "note", "praise" } }
local TARGET = { type = "string", minLength = 1, description = "Pull request URL or canonical Atlas target. Use this or branch." }
local BRANCH = {
	type = "string",
	minLength = 1,
	description = "Branch of the repository maki runs in, for notes before there is a pull request. Use this or target.",
}
local ID = { type = "string", minLength = 1, description = "Note id from atlas_notes_list." }

local function failure(message)
	return { llm_output = "error: " .. message, is_error = true }
end

-- Collected from the callbacks, since jobwait only keeps the last lines of each stream.
local function atlas_notes(args)
	local stdout, stderr = {}, {}
	local argv = { "atlas-notes" }
	for _, arg in ipairs(args) do
		argv[#argv + 1] = arg
	end
	local id, err = maki.fn.jobstart(argv, {
		on_stdout = function(_, line)
			stdout[#stdout + 1] = line
		end,
		on_stderr = function(_, line)
			stderr[#stderr + 1] = line
		end,
	})
	if not id then
		return failure(err)
	end
	local result, wait_err = maki.fn.jobwait(id, 30000)
	if not result then
		return failure(wait_err)
	end
	if result.exit_code ~= 0 then
		local message = table.concat(stderr, "\n"):match("^%s*(.-)%s*$")
		return failure(message ~= "" and message or "atlas-notes failed")
	end
	return table.concat(stdout, "\n")
end

local function push(args, flag, value)
	if value ~= nil and value ~= maki.NIL then
		args[#args + 1] = flag
		args[#args + 1] = type(value) == "number" and ("%d"):format(value) or tostring(value)
	end
end

local function push_target(args, input)
	if input.branch ~= nil and input.branch ~= maki.NIL then
		push(args, "--branch", input.branch)
	else
		push(args, "--target", input.target)
	end
end

maki.api.register_tool({
	name = "atlas_notes_list",
	description = "List local Atlas review notes, optionally limited to one pull request or branch.",
	permission = "run",
	schema = {
		type = "object",
		properties = { target = TARGET, branch = BRANCH },
	},
	handler = function(input)
		local args = { "list" }
		push_target(args, input)
		return atlas_notes(args)
	end,
})

maki.api.register_tool({
	name = "atlas_notes_add",
	description = "Add a private Atlas note to the diff of a pull request or branch.",
	permission = "run",
	schema = {
		type = "object",
		properties = {
			target = TARGET,
			branch = BRANCH,
			commit = {
				type = "string",
				minLength = 1,
				description = "Commit the note's lines refer to: the pull request head, or HEAD for a branch. For lines that are not committed yet, use the output of `git stash create`.",
			},
			file = { type = "string", minLength = 1, description = "Repository-relative file path." },
			start_line = {
				type = "integer",
				minimum = 1,
				description = "First line of the note, 1-based, in that commit. Omit for a file note.",
			},
			end_line = { type = "integer", minimum = 1, description = "Last line of a multi-line note. Defaults to start_line." },
			body = { type = "string", minLength = 1, description = "Review note body." },
			context = {
				type = "string",
				description = "Source lines of the note, separated by newlines. Shown with the note in Atlas. Needs start_line.",
			},
			type = NOTE_TYPE,
		},
		required = { "commit", "file", "body" },
	},
	handler = function(input)
		local args = { "add" }
		push_target(args, input)
		push(args, "--commit", input.commit)
		push(args, "--file", input.file)
		push(args, "--body", input.body)
		push(args, "--start-line", input.start_line)
		push(args, "--end-line", input.end_line)
		push(args, "--context", input.context)
		push(args, "--type", input.type)
		return atlas_notes(args)
	end,
})

maki.api.register_tool({
	name = "atlas_notes_update",
	description = "Change the body, type, or resolved state of an Atlas note. Its file and lines cannot change.",
	permission = "run",
	schema = {
		type = "object",
		properties = {
			target = TARGET,
			branch = BRANCH,
			id = ID,
			body = { type = "string", minLength = 1, description = "New note body." },
			type = NOTE_TYPE,
			resolved = { type = "boolean", description = "Mark the note resolved or open." },
		},
		required = { "id" },
	},
	handler = function(input)
		local args = { "update" }
		push_target(args, input)
		push(args, "--id", input.id)
		push(args, "--body", input.body)
		push(args, "--type", input.type)
		push(args, "--resolved", input.resolved)
		return atlas_notes(args)
	end,
})

maki.api.register_tool({
	name = "atlas_notes_delete",
	description = "Delete an Atlas note.",
	permission = "run",
	schema = {
		type = "object",
		properties = { target = TARGET, branch = BRANCH, id = ID },
		required = { "id" },
	},
	handler = function(input)
		local args = { "delete" }
		push_target(args, input)
		push(args, "--id", input.id)
		return atlas_notes(args)
	end,
})
