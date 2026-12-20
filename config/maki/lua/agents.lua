-- Named subagents from ~/.config/maki/agents/*.md.
local AGENTS_DIR = maki.fs.joinpath(maki.env.config_dir(), "agents")

-- maki's subagent prompt expects these.
local BASE_TOOLS = { "batch", "index", "code_execution" }
local WRITE_TOOLS = { write = true, edit = true, multiedit = true, edit_lines = true }

local function failure(message)
	return { llm_output = "error: " .. message, is_error = true }
end

local function parse_frontmatter(content)
	local head, body = content:match("^%-%-%-\r?\n(.-)\r?\n%-%-%-\r?\n(.*)$")
	if not head then
		return {}, content
	end
	local fields = {}
	for line in head:gmatch("[^\r\n]+") do
		local key, value = line:match("^([%w_%-]+):%s*(.-)%s*$")
		if key then
			fields[key] = (value:gsub('^"(.*)"$', "%1"))
		end
	end
	return fields, body
end

local function parse_tools(list)
	if not list then
		return nil, false
	end
	local tools, writes = {}, false
	for name in list:gmatch("[^,%s]+") do
		writes = writes or WRITE_TOOLS[name] == true
		tools[#tools + 1] = name
	end
	for _, name in ipairs(BASE_TOOLS) do
		tools[#tools + 1] = name
	end
	return tools, writes
end

local function load_agents()
	local agents, names = {}, {}
	for _, entry in ipairs(maki.fs.dir(AGENTS_DIR) or {}) do
		local file = entry[1]
		if entry[2] ~= "directory" and file:match("%.md$") then
			local content = maki.fs.read(maki.fs.joinpath(AGENTS_DIR, file))
			if content then
				local fm, body = parse_frontmatter(content)
				local name = fm.name or (file:gsub("%.md$", ""))
				local tools, writes = parse_tools(fm.tools)
				agents[name] = {
					name = name,
					display_name = fm.display_name or name,
					description = fm.description or "",
					model = fm.model,
					thinking = fm.thinking,
					background = fm.run_in_background == "true",
					tools = tools,
					writes = writes,
					mcp = fm.mcp == "true",
					prompt = body,
				}
				names[#names + 1] = name
			end
		end
	end
	table.sort(names)
	return agents, names
end

local agents, names = load_agents()
if #names == 0 then
	return
end

local lines = {
	"Run one of the user's named specialist agents. Handle bounded work directly; delegate only when a substantial independent investigation will save time or a specialist review will materially improve confidence.",
	"- Give the agent a bounded question, relevant paths, constraints, and expected output. It starts fresh, so inline the context it needs.",
	"- Run independent agents in parallel. Reuse their findings; repeat checks only for missing or conflicting evidence.",
	"- The result is not shown to the user. You own synthesis, decisions, and follow-up actions.",
	"",
	"Agents:",
}
for _, name in ipairs(names) do
	lines[#lines + 1] = ("- `%s`: %s"):format(name, agents[name].description)
end

local function resolve_model(ctx, agent)
	local model, err = maki.agent.resolve_model(ctx, { spec = agent.model })
	if model then
		return model, ""
	end
	local fallback, fallback_err = maki.agent.resolve_model(ctx, {})
	if not fallback then
		return nil, fallback_err
	end
	return fallback, ("[%s unavailable (%s), ran on %s]\n\n"):format(tostring(agent.model), tostring(err), fallback.spec)
end

local function run(sess, agent, prompt)
	local result, err = sess:prompt(prompt)
	if err then
		if result and result.text ~= "" then
			return failure(("%s interrupted (%s). Partial output:\n%s"):format(agent.name, err, result.text))
		end
		return failure(agent.name .. ": " .. err)
	end
	if result.text == "" then
		return failure(agent.name .. " returned no text")
	end
	return { llm_output = result.text, format = "markdown" }
end

maki.api.register_tool({
	name = "subagent",
	description = table.concat(lines, "\n"),
	kind = "execute",
	audiences = { "main" },
	schema = {
		type = "object",
		required = { "agent", "description", "prompt" },
		additionalProperties = false,
		properties = {
			agent = { type = "string", enum = names, description = "Which agent to run" },
			description = { type = "string", description = "Short (3-5 words) description of the task" },
			prompt = { type = "string", description = "Detailed task for the agent, with the context it needs" },
		},
	},
	header = function(input)
		return ("%s: %s"):format(input.agent or "?", input.description or "")
	end,
	handler = function(input, ctx)
		local agent = agents[input.agent]
		if not agent then
			return failure("unknown agent " .. tostring(input.agent))
		end
		local model, note = resolve_model(ctx, agent)
		if not model then
			return failure(note)
		end
		local tools, tools_err = maki.agent.tools(ctx, {
			audience = "general_sub",
			only = agent.tools,
			spec = model.spec,
			mcp = agent.mcp,
		})
		if not tools then
			return failure(tools_err)
		end
		local system, system_err = maki.agent.system_prompt(ctx, {
			prompt_id = agent.writes and "general" or "research",
			instructions = agent.prompt,
			tools = tools,
		})
		if not system then
			return failure(system_err)
		end
		local sess, sess_err = maki.agent.session(ctx, {
			model_spec = model.spec,
			system = system,
			tools = tools,
			mcp = agent.mcp,
			name = agent.display_name,
			thinking = agent.thinking,
		})
		if not sess then
			return failure(sess_err)
		end
		local function receipt()
			return "Subagent " .. agent.display_name
		end
		local ok, out = pcall(function()
			ctx:on_background(receipt)
			if agent.background then
				ctx:background()
			end
			return run(sess, agent, input.prompt)
		end)
		sess:close(ok and out or { llm_output = tostring(out), is_error = true })
		if not ok then
			error(out, 0)
		end
		if note ~= "" then
			out.llm_output = note .. out.llm_output
		end
		return out
	end,
})
