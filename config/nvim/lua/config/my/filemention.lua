local M = {}

local ENABLED_FILETYPES = { "markdown", "text", "gitcommit", "norg" }

local function buffer_root()
	local vault = vim.g.obsidian_vault
	if vault and vault ~= "" then
		local file = vim.api.nvim_buf_get_name(0)
		if file:sub(1, #vault) == vault then
			return vault
		end
	end
	local out = vim.fn.systemlist("git rev-parse --show-toplevel")
	if vim.v.shell_error == 0 and out[1] and out[1] ~= "" then
		return out[1]
	end
	return nil
end

local function list_files(root)
	local cmd
	if vim.fn.executable("rg") == 1 then
		cmd = { "rg", "--files", "--hidden", "--glob", "!.git/*", root }
	elseif vim.fn.executable("fd") == 1 then
		cmd = { "fd", "--type", "f", "--hidden", "--exclude", ".git", ".", root }
	else
		cmd = { "find", root, "-type", "f", "-not", "-path", "*/.git/*" }
	end
	return vim.fn.systemlist(cmd)
end

function M.new()
	return setmetatable({}, { __index = M })
end

function M:enabled()
	return vim.bo.buftype == "" and vim.tbl_contains(ENABLED_FILETYPES, vim.bo.filetype)
end

function M:get_trigger_characters()
	return { "@" }
end

function M:get_completions(ctx, callback)
	-- The @mention before the cursor, which the chosen file replaces.
	local start = ctx.line:sub(1, ctx.cursor[2]):match("()@[%w./_-]*$")
	local root = start and buffer_root()
	if not root then
		callback({ items = {}, is_incomplete_backward = false, is_incomplete_forward = false })
		return
	end

	local range = {
		start = { line = ctx.cursor[1] - 1, character = start - 1 },
		["end"] = { line = ctx.cursor[1] - 1, character = ctx.cursor[2] },
	}
	local items = {}
	for _, abs in ipairs(list_files(root)) do
		local mention = "@" .. abs:gsub("^" .. vim.pesc(root) .. "/?", "")
		table.insert(items, {
			label = mention,
			filterText = mention,
			kind = require("blink.cmp.types").CompletionItemKind.File,
			textEdit = { newText = mention, range = range },
		})
	end
	callback({ items = items, is_incomplete_backward = false, is_incomplete_forward = false })
end

return M
