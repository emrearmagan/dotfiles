local function augroup(name)
	return vim.api.nvim_create_augroup("user_" .. name, { clear = true })
end

-- Check if we need to reload the file when it changed.
vim.api.nvim_create_autocmd({ "FocusGained", "TermClose", "TermLeave" }, {
	group = augroup("checktime"),
	callback = function()
		if vim.o.buftype ~= "nofile" then
			vim.cmd("checktime")
		end
	end,
})

-- Also check on buffer enter and cursor hold.
vim.api.nvim_create_autocmd({ "BufEnter", "CursorHold", "CursorHoldI", "FocusGained" }, {
	group = augroup("checktime_events"),
	command = "if mode() != 'c' | checktime | endif",
	pattern = { "*" },
})

-- Highlight on yank.
vim.api.nvim_create_autocmd("TextYankPost", {
	group = augroup("highlight_yank"),
	callback = function()
		vim.hl.hl_op({ higroup = "Visual", timeout = 150 })
	end,
})

-- Resize splits if window got resized.
vim.api.nvim_create_autocmd({ "VimResized" }, {
	group = augroup("resize_splits"),
	callback = function()
		local current_tab = vim.fn.tabpagenr()
		vim.cmd("tabdo wincmd =")
		vim.cmd("tabnext " .. current_tab)
	end,
})

-- Close quickfix and side panels when quitting the last normal window, so Neovim quits too.
vim.api.nvim_create_autocmd("QuitPre", {
	group = augroup("close_last_panels"),
	callback = function()
		local panels = { qf = true, trouble = true, ["neo-tree"] = true }
		if panels[vim.bo.filetype] then
			return
		end

		local current = vim.api.nvim_get_current_win()
		local others = vim.tbl_filter(function(win)
			return win ~= current and vim.api.nvim_win_get_config(win).relative == ""
		end, vim.api.nvim_tabpage_list_wins(0))
		for _, win in ipairs(others) do
			if not panels[vim.bo[vim.api.nvim_win_get_buf(win)].filetype] then
				return
			end
		end

		for _, win in ipairs(others) do
			vim.api.nvim_win_close(win, true)
		end
	end,
})

-- Close some filetypes with <q>.
vim.api.nvim_create_autocmd("FileType", {
	group = augroup("close_with_q"),
	pattern = {
		"PlenaryTestPopup",
		"checkhealth",
		"dbout",
		"gitsigns-blame",
		"grug-far",
		"help",
		"lspinfo",
		"neotest-output",
		"neotest-output-panel",
		"neotest-summary",
		"notify",
		"qf",
		"spectre_panel",
		"startuptime",
		"tsplayground",
		"gitsigns-blame",
		"DiffviewFileHistory",
		"nvim-undotree", -- 0.12 undotree plugin
	},
	callback = function(event)
		vim.bo[event.buf].buflisted = false
		vim.schedule(function()
			vim.keymap.set("n", "q", function()
				vim.cmd("close")
				pcall(vim.api.nvim_buf_delete, event.buf, { force = true })
			end, {
				buffer = event.buf,
				silent = true,
				desc = "Quit buffer",
			})
		end)
	end,
})

vim.api.nvim_create_autocmd("FileType", {
	group = augroup("qf_remove_entry"),
	pattern = "qf",
	callback = function(event)
		local opts = { buffer = event.buf, silent = true, desc = "Remove list entry" }

		local path_pattern = [[\s\zs\%(\.\./\|\./\|\~\/\|/\).\{-}\ze\s*│]]
		local has_match = vim.iter(vim.fn.getmatches()):any(function(match)
			return match.group == "Comment" and match.pattern == path_pattern
		end)
		if not has_match then
			vim.fn.matchadd("Comment", path_pattern)
		end

		local function remove_entries(rows)
			local location = vim.fn.getwininfo(vim.api.nvim_get_current_win())[1].loclist == 1
			local what = { id = 0, items = 0 }
			local list = location and vim.fn.getloclist(0, what) or vim.fn.getqflist(what)

			for i = #rows, 1, -1 do
				if list.items[rows[i]] then
					table.remove(list.items, rows[i])
				end
			end
			local update = { id = list.id, items = list.items }
			if location then
				vim.fn.setloclist(0, {}, "r", update)
			else
				vim.fn.setqflist({}, "r", update)
			end
		end

		vim.keymap.set("n", "dd", function()
			remove_entries({ vim.fn.line(".") })
		end, opts)

		vim.keymap.set("x", "d", function()
			vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Esc>", true, false, true), "x", false)
			local s, e = vim.fn.line("'<"), vim.fn.line("'>")
			if s > e then
				s, e = e, s
			end
			local rows = {}
			for i = s, e do
				table.insert(rows, i)
			end
			remove_entries(rows)
		end, opts)
	end,
})

vim.api.nvim_create_autocmd("FileType", {
	group = augroup("gitcommit_ai"),
	pattern = "gitcommit",
	callback = function(event)
		vim.keymap.set({ "n", "i" }, "<C-g>", function()
			local output = vim.fn.tempname()
			vim.cmd.stopinsert()
			vim.cmd("botright 12new")
			local window = vim.api.nvim_get_current_win()
			vim.bo.bufhidden = "wipe"
			vim.fn.jobstart({ "sh", "-c", 'ai-commit-msg > "$1"', "ai-commit-msg", output }, {
				term = true,
				on_exit = vim.schedule_wrap(function(_, status)
					if status == 0 then
						local message = vim.fn.readfile(output)
						vim.api.nvim_win_close(window, true)
						vim.api.nvim_buf_set_lines(event.buf, 0, 1, false, message)
					end
					vim.fn.delete(output)
				end),
			})
			vim.cmd.startinsert()
		end, { buffer = event.buf, desc = "Generate AI commit message" })
	end,
})

vim.api.nvim_create_autocmd({ "FileType" }, {
	group = augroup("json_conceal"),
	pattern = { "json", "jsonc", "json5" },
	callback = function()
		vim.opt_local.conceallevel = 0
	end,
})

local prose_filetypes = { markdown = true, text = true, gitcommit = true }
vim.api.nvim_create_autocmd({ "FileType", "BufWinEnter" }, {
	group = augroup("wrap_prose"),
	callback = function(event)
		if not prose_filetypes[vim.bo[event.buf].filetype] then
			return
		end
		vim.opt_local.wrap = true
		vim.opt_local.linebreak = true
		vim.opt_local.breakindent = true
	end,
})

vim.api.nvim_create_autocmd({ "BufRead", "BufNewFile" }, {
	group = augroup("env_filetype"),
	pattern = { "*.env", ".env.*" },
	callback = function()
		vim.opt_local.filetype = "sh"
	end,
})

local function truncate_qf_path(path, width)
	if #path <= width then
		return path
	end
	if width <= 2 then
		return path:sub(-width)
	end

	local suffix = path:sub(-(width - 2))
	local separator = suffix:find("[/\\]")
	if separator then
		suffix = suffix:sub(separator)
	end
	return ".." .. suffix
end

-- Columnized formatting for quickfix entries: "<filename> <path> │<lnum>:<col>│<type> <text>"
function _G.qftf(info)
	local fn = vim.fn
	local items
	if info.quickfix == 1 then
		items = fn.getqflist({ id = info.id, items = 0 }).items
	else
		items = fn.getloclist(info.winid, { id = info.id, items = 0 }).items
	end
	local limit = 31
	local location_fmt = "%-" .. limit .. "s"
	local valid_fmt = "%s │%5d:%-3d│%s %s"
	local ret = {}
	for i = info.start_idx, info.end_idx do
		local e = items[i]
		local str
		if e.valid == 1 then
			local location = ""
			if e.bufnr > 0 then
				local path = fn.bufname(e.bufnr)
				if path == "" then
					location = "[No Name]"
				else
					local filename = fn.fnamemodify(path, ":t")
					local parent = fn.fnamemodify(path, ":h"):gsub("^" .. vim.env.HOME, "~")
					if parent ~= "." then
						if not parent:match("^[/~.]") then
							parent = "./" .. parent
						end
						local path_width = limit - #filename - 1
						if path_width >= 4 then
							location = filename .. " " .. truncate_qf_path(parent, path_width)
						else
							location = truncate_qf_path(filename, limit)
						end
					else
						location = truncate_qf_path(filename, limit)
					end
				end
				location = location_fmt:format(location)
			end
			local lnum = e.lnum > 99999 and -1 or e.lnum
			local col = e.col > 999 and -1 or e.col
			local qtype = e.type == "" and "" or " " .. e.type:sub(1, 1):upper()
			str = valid_fmt:format(location, lnum, col, qtype, e.text)
		else
			str = e.text
		end
		table.insert(ret, str)
	end
	return ret
end

vim.o.quickfixtextfunc = "{info -> v:lua._G.qftf(info)}"
