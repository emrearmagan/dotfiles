local ListPicker = require("maki.list_picker")
local clipboard = require("clipboard")

local MAX_ASSISTANT_MESSAGES = 20
local SHELL_LANGS = { [""] = true, bash = true, sh = true, shell = true, zsh = true }
local COMMANDS = {}
for _, name in ipairs({
	"brew", "cd", "chmod", "cp", "curl", "docker", "find", "gh", "git", "grep", "jq", "ls", "maki", "make",
	"mkdir", "mv", "npm", "npx", "pnpm", "pi", "rg", "rm", "sed", "ssh", "tmux", "yarn",
}) do
	COMMANDS[name] = true
end

local function trim(text)
	return text:match("^%s*(.-)%s*$")
end

local function strip_prompt(line)
	return line:match("^%s*%$%s+(.+)$") or line:match("^%s*❯%s+(.+)$") or line:match("^%s*>%s+(.+)$") or line
end

local function looks_like_command(line)
	if line:match("^[%w][%w _-]*:$") then
		return false
	end
	if line:match("^[./~]%S") then
		return true
	end
	local rest = line
	while true do
		local after = rest:match("^[A-Z_]+=%S+%s+(.*)$")
		if not after then
			break
		end
		rest = after
	end
	local word = rest:match("^%a+")
	return word ~= nil and COMMANDS[word] == true and not rest:sub(#word + 1, #word + 1):match("[%w_]")
end

local function extract(text, source, choices, seen)
	local function add(command)
		if command ~= "" and not seen[command] then
			seen[command] = true
			local label, extra = command:match("^[^\n]*"), select(2, command:gsub("\n", ""))
			if extra > 0 then
				label = ("%s (+%d %s)"):format(label, extra, extra == 1 and "line" or "lines")
			end
			choices[#choices + 1] = { label = label, detail = source, command = command }
		end
	end
	for lang, body in text:gmatch("```(%w*)[ \t]*\n(.-)```") do
		if SHELL_LANGS[lang:lower()] then
			add(trim(body))
		end
	end
	for line in text:gmatch("[^\n]+") do
		if not line:find("```", 1, true) then
			local command = trim(strip_prompt(line))
			if looks_like_command(command) then
				add(command)
			end
		end
	end
end

local function recent_commands()
	local messages, err = maki.session.messages({ last = 200 })
	if not messages then
		return nil, err
	end
	local choices, seen, count = {}, {}, 0
	for i = #messages, 1, -1 do
		local msg = messages[i]
		if msg.role == "assistant" and msg.kind == "turn" then
			count = count + 1
			local parts = {}
			for _, block in ipairs(msg.content or {}) do
				if block.type == "text" then
					parts[#parts + 1] = block.text
				end
			end
			local source = count == 1 and "last assistant message" or (count .. " assistant messages ago")
			extract(table.concat(parts, "\n"), source, choices, seen)
			if count >= MAX_ASSISTANT_MESSAGES then
				break
			end
		end
	end
	return choices
end

local function copy_command()
	local choices, err = recent_commands()
	if not choices then
		maki.ui.flash("Cannot read the session: " .. tostring(err))
		return
	end
	if #choices == 0 then
		maki.ui.flash("No commands found in recent assistant messages.")
		return
	end
	local event = ListPicker.open(choices, {
		title = " Copy command ",
		footer = { { "Enter", "copy" }, { "Esc", "cancel" } },
	})
	if event.type ~= "choice" then
		return
	end
	local ok, copy_err = clipboard.copy(event.item.command)
	maki.ui.flash(ok and ("Copied command: " .. event.item.label) or ("Copy failed: " .. tostring(copy_err)))
end

maki.api.register_command({
	name = "/copy-command",
	description = "Pick a recent assistant command and copy it to the clipboard",
	handler = copy_command,
})

maki.api.register_command({
	name = "/cpc",
	description = "Alias for /copy-command",
	handler = copy_command,
})
