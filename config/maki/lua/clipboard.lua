local M = {}

-- Jobs take no stdin, so the text goes through an env var.
function M.copy(text)
	local id, err = maki.fn.jobstart('printf "%s" "$MAKI_CLIPBOARD" | pbcopy', { env = { MAKI_CLIPBOARD = text } })
	if not id then
		return nil, err
	end
	local result, wait_err = maki.fn.jobwait(id, 5000)
	if not result then
		return nil, wait_err
	end
	if result.exit_code ~= 0 then
		return nil, "pbcopy exited with " .. tostring(result.exit_code)
	end
	return true
end

maki.api.register_tool({
	name = "copy_to_clipboard",
	description = "Copy text to the user's system clipboard. Use this when the user asks you to put something in their clipboard, write a draft reply to clipboard, or copy any generated text for easy pasting. The text will be available for pasting immediately.",
	permission = "run",
	schema = {
		type = "object",
		properties = {
			text = { type = "string", description = "The text to copy to the clipboard" },
		},
		required = { "text" },
	},
	handler = function(input)
		local text = input.text or ""
		if text:match("^%s*$") then
			return { llm_output = "error: no text provided to copy", is_error = true }
		end
		local ok, err = M.copy(text)
		if not ok then
			return { llm_output = "error: failed to copy to clipboard: " .. tostring(err), is_error = true }
		end
		local count = utf8.len(text) or #text
		maki.ui.flash(("Copied %d characters to clipboard"):format(count))
		local preview = count > 100 and text:sub(1, utf8.offset(text, 101) - 1) .. "..." or text
		return ("Successfully copied %d characters to clipboard.\n\nPreview:\n%s"):format(count, preview)
	end,
})

return M
