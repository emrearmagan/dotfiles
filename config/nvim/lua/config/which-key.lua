local wk = require("which-key")
local snacks = require("snacks")

-------------------- Keybindings ------------------------
wk.add({
	-- ╭────────────────────────────────────────────────────╮
	-- │                     Common                        │
	-- ╰────────────────────────────────────────────────────╯
	{ "j", "v:count == 0 ? 'gj' : 'j'", desc = "Down", mode = { "n", "x" }, expr = true, silent = true },
	{ "k", "v:count == 0 ? 'gk' : 'k'", desc = "Up", mode = { "n", "x" }, expr = true, silent = true },
	{ "J", "mzJ`z", desc = "Join lines (cursor stays)", mode = "n" },
	{ "p", "p=`]", desc = "Paste and reindent", mode = "n" },
	{ "P", "P=`]", desc = "Paste before and reindent", mode = "n" },
	{ "jk", "<ESC>", desc = "Exit insert mode", mode = "i" },

	-- Disable plain <Space> in normal mode so it doesn't move the cursor when used as <leader>
	-- (prevents accidental motion if <Space> is pressed alone)
	{ " ", "<Nop>", desc = "Leader key noop", mode = "n" },
	{ "<leader>a", group = "Apps", icon = "󰀻" },
	{ "<leader>ag", "<cmd>Atlas pulls github<cr>", desc = "GitHub", silent = true },
	{ "<leader>al", "<cmd>Atlas pulls gitlab<cr>", desc = "GitLab", silent = true },
	{ "<leader>aG", "<cmd>Atlas issues github<cr>", desc = "GitHub Issues", silent = true },
	{ "<leader>aL", "<cmd>Atlas issues gitlab<cr>", desc = "GitLab Issues", silent = true },
	{
		"<leader>aD",
		"<cmd>Dockyard<cr>",
		desc = "Docker",
		icon = { cat = "filetype", name = "dockerfile" },
		silent = true,
	},
	{ "<leader>ad", "<cmd>DBUIFull<cr>", desc = "Database", silent = true },
	{
		"<leader>ac",
		function()
			snacks.dashboard.pick("files", { cwd = vim.fn.stdpath("config") })
		end,
		desc = "Config",
		icon = { cat = "filetype", name = "conf" },
		silent = true,
	},

	-- Disable command-line window (q:) as its annoying
	{
		"q:",
		"<nop>",
		desc = "Disable command-line window",
		mode = "n",
		hidden = true,
	},

	{ "<C-d>", "<C-d>zz", desc = "Half-page down & center", mode = "n" },
	{ "<C-u>", "<C-u>zz", desc = "Half-page up & center", mode = "n" },

	{ "n", "nzzzv", desc = "Next search result (centered)", mode = "n" },
	{ "N", "Nzzzv", desc = "Previous search result (centered)", mode = "n" },

	-- Currently overlapping with debugger mappings. But might add them later
	-- { "<leader>d", '"_d', desc = "Delete without yank", mode = "n" },
	-- { "<leader>d", '"_d', desc = "Delete without yank", mode = "v" },

	{ "J", ":m '>+1<CR>gv=gv", desc = "Move selection down", mode = "v" },
	{ "K", ":m '<-2<CR>gv=gv", desc = "Move selection up", mode = "v" },

	-- Override Neovim's default LSP keymaps with Snacks equivalents
	{
		"gra",
		function()
			-- vim.lsp.buf.code_action()
			require("actions-preview").code_actions()
		end,
		desc = "Code Actions",
		mode = { "n", "v" },
	},
	{
		"gri",
		function()
			require("snacks.picker").lsp_implementations()
		end,
		desc = "Go to Implementation (Snacks)",
		icon = "󰅩",
	},
	{
		"grr",
		function()
			require("snacks.picker").lsp_references()
		end,
		desc = "Find References (Snacks)",
	},
	{
		"grt",
		function()
			require("snacks.picker").lsp_type_definitions()
		end,
		desc = "Go to Type Definition (Snacks)",
		icon = "",
	},

	{
		"gs",
		function()
			require("snacks.picker").lsp_symbols()
		end,
		desc = "Outline (Snacks Symbols)",
		icon = "",
	},
	{
		"gd",
		function()
			require("snacks.picker").lsp_definitions()
		end,
		desc = "Go to Definition (Snacks)",
		icon = "󰅩",
	},
	{
		"gD",
		function()
			require("snacks.picker").lsp_declarations()
		end,
		desc = "Go to Declaration (Snacks)",
		icon = "󰅩",
	},

	-- Hover & Signature
	{
		"K",
		function()
			vim.lsp.buf.hover({
				border = "rounded",
				max_width = math.floor(vim.o.columns * 0.8),
				max_height = math.floor(vim.o.lines * 0.8),
			})
		end,
		desc = "Hover Documentation",
		icon = "󰈙",
	},
	-- Currently used by tmux for pane navigation
	-- { "<C-;>", vim.lsp.buf.signature_help, desc = "Signature Help", mode = { "i", "n" } },

	-- Diagnostic Movement
	{
		"[d",
		function()
			vim.diagnostic.jump({ count = -1, float = true })
		end,
		desc = "Previous Diagnostic",
	},
	{
		"]d",
		function()
			vim.diagnostic.jump({ count = 1, float = true })
		end,
		desc = "Next Diagnostic",
	},

	-- Words Navigation (Snacks)
	{
		"[w",
		function()
			require("snacks.words").jump(-1)
		end,
		desc = "Previous Reference",
		icon = "",
	},
	{
		"]w",
		function()
			require("snacks.words").jump(1)
		end,
		desc = "Next Reference",
		icon = "",
	},

	-- ╭────────────────────────────────────────────────────╮
	-- │               Tabs / Splits / Buffers              │
	-- ╰────────────────────────────────────────────────────╯
	{ "<C-n>", "<cmd>BufferLineCycleNext<CR>", desc = "Next Buffer", mode = "n" },
	{ "<C-p>", "<cmd>BufferLineCyclePrev<CR>", desc = "Previous Buffer", mode = "n" },
	{ "<Tab>", "<cmd>BufferLineCycleNext<CR>", desc = "Next Buffer", mode = "n" },
	{ "<S-Tab>", "<cmd>BufferLineCyclePrev<CR>", desc = "Previous Buffer", mode = "n" },
	-- Without this, Ctrl-i also triggers the <Tab> mapping above. Mapping it to itself keeps it as jump forward.
	{ "<C-i>", "<C-i>", desc = "Jump forward", mode = "n" },
	{
		"<C-x>",
		function()
			local bufnr = vim.api.nvim_get_current_buf()
			local listed = vim.fn.getbufinfo({ buflisted = 1 })
			if #listed > 1 then
				vim.cmd("bnext | bdelete " .. bufnr)
			else
				vim.cmd("enew | bdelete " .. bufnr)
			end
		end,
		desc = "Close current buffer",
	},
	-- { "<C-x>", "<cmd>bdelete<CR>", desc = "Close current buffer", mode = "n" },

	-- ╭────────────────────────────────────────────────────╮
	-- │                      Tree                          │
	-- ╰────────────────────────────────────────────────────╯
	{
		"<leader> ",
		function()
			local mini_files = require("mini.files")
			local is_open = false

			for _, win_id in ipairs(vim.api.nvim_list_wins()) do
				local buf_id = vim.api.nvim_win_get_buf(win_id)
				if vim.bo[buf_id].filetype == "minifiles" then
					is_open = true
					break
				end
			end

			if is_open then
				mini_files.close()
				return
			end

			--- Open the current file's directory if a file is open, otherwise open the current working directory
			local cwd = vim.fs.normalize(vim.uv.cwd())
			local file = vim.api.nvim_buf_get_name(0)
			local path = file ~= "" and file or cwd
			mini_files.open(vim.fs.normalize(path), false)
		end,
		desc = "which_key_ignore",
	},
	{ "<leader>.", "<cmd>Neotree toggle reveal<CR>", desc = "which_key_ignore" },
	{ "<leader>m", "<cmd>MyMarks<CR>", desc = "Marks", icon = "" },

	-- ╭────────────────────────────────────────────────────╮
	-- │                  Search (FzfLua)                   │
	-- ╰────────────────────────────────────────────────────╯
	{ "<leader>f", group = "Search" },
	{
		"<leader>ff",
		function()
			snacks.picker.files({ hidden = true, no_ignore = false })
		end,
		desc = "Find files",
	},
	{
		"<leader>fg",
		function()
			snacks.picker.grep({ hidden = true, no_ignore = false })
		end,
		desc = "Grep",
	},
	{
		"<leader>f/",
		function()
			require("snacks.picker").grep_word()
		end,
		desc = "Search word under cursor",
	},
	{
		"<leader>fl",
		function()
			require("snacks.picker").lines()
		end,
		desc = "Search current buffer",
	},
	{ "<leader>fm", "<cmd>MyAllMarks<CR>", desc = "Marks" },
	{
		"<leader>fh",
		function()
			snacks.picker.help()
		end,
		desc = "Search help",
	},

	{
		"<leader>fq",
		function()
			require("snacks.picker").qflist()
		end,
		desc = "Quickfix List (Snacks)",
	},

	{ "<leader>fo", ":!open %:h<CR>", desc = "Open in Finder" },
	{
		"<leader>fs",
		function()
			snacks.picker.lsp_symbols()
		end,
		desc = "Document Symbols (Snacks)",
	},
	{
		"<leader>fS",
		function()
			snacks.picker.lsp_workspace_symbols()
		end,
		desc = "Workspace Symbols (Snacks)",
	},

	-- ╭────────────────────────────────────────────────────╮
	-- │                 Quick / File Actions               │
	-- ╰────────────────────────────────────────────────────╯
	{ "<leader>q", group = "Quick / File" },
	{
		"<leader>qt",
		"<cmd>MyTodoList<CR>",
		desc = "Find todos",
	},
	{
		"<leader>qb",
		function()
			require("config.my.buffer-list").toggle()
		end,
		desc = "Buffers",
	},
	{
		"<leader>qd",
		function()
			vim.fn.setloclist(0, {}, "r", {
				title = "Diagnostics",
				items = vim.diagnostic.toqflist(vim.diagnostic.get()),
			})
			vim.cmd("lopen")
		end,
		desc = "Workspace Diagnostics (Location List)",
	},
	{
		"<leader>qq",
		function()
			local open = vim.iter(vim.api.nvim_list_wins()):any(function(w)
				return vim.bo[vim.api.nvim_win_get_buf(w)].buftype == "quickfix"
			end)
			if open then
				vim.cmd("cclose")
			elseif vim.tbl_isempty(vim.fn.getqflist()) then
				vim.notify("Quickfix is empty")
			else
				vim.cmd("copen")
			end
		end,
		desc = "Quickfix",
	},

	{
		"<leader>qa",
		function()
			snacks.bufdelete.other()
		end,
		desc = "Close all except current",
		mode = "n",
	},

	{
		"<leader>q=",
		function()
			vim.fn.setqflist({
				{
					bufnr = vim.api.nvim_get_current_buf(),
					lnum = vim.fn.line("."),
					col = vim.fn.col("."),
					text = vim.api.nvim_get_current_line(),
				},
			}, "a")
			vim.notify("Added to quickfix")
		end,
		desc = "Quickfix: Add current line",
	},
	{ "<leader>qS", ":wa<CR>", desc = "Save all files", mode = "n" },
	{
		"<leader>qr",
		function()
			local session = vim.fn.stdpath("state") .. "/restart_session.vim"
			vim.cmd("mksession! " .. vim.fn.fnameescape(session))
			vim.cmd("restart source " .. vim.fn.fnameescape(session))
		end,
		desc = "Restart Neovim",
	},

	{
		"<leader>qM",
		function()
			-- Delete all marks in current buffer
			vim.cmd("delmarks!")
			-- Delete all global marks (A-Z) and numbered marks (0-9)
			vim.cmd("delm A-Z0-9")
			-- Also clear jumplist to remove ` marks
			vim.cmd("clearjumps")

			vim.notify("All marks and jumps deleted", vim.log.levels.INFO)
		end,
		desc = "Marks: Delete all",
	},

	-- ╭────────────────────────────────────────────────────╮
	-- │                   LSP / Code Tools                 │
	-- ╰────────────────────────────────────────────────────╯
	{ "<leader>c", group = "Code / LSP" },

	-- Core LSP Actions
	{
		"<leader>ca",
		function()
			require("actions-preview").code_actions()
		end,
		desc = "Code Actions",
		mode = { "n", "v" },
	},
	{
		"<leader>cf",
		function()
			local range
			local mode = vim.fn.mode()
			if mode == "v" or mode == "V" or mode == "\22" then
				local first, last = vim.fn.line("v"), vim.fn.line(".")
				first, last = math.min(first, last), math.max(first, last)
				-- Include the complete selected lines, including the final character.
				range = { start = { first, 0 }, ["end"] = { last, #vim.fn.getline(last) } }
			end
			require("conform").format({ async = true, lsp_format = "fallback", range = range })
		end,
		desc = "Format File",
		mode = { "n", "v" },
	},

	-- Diagnostics
	{
		"<leader>cd",
		function()
			require("snacks.picker").diagnostics_buffer()
		end,
		desc = "Buffer Diagnostics (Snacks)",
	},
	{
		"<leader>cD",
		function()
			require("snacks.picker").diagnostics()
		end,
		desc = "Workspace Diagnostics (Snacks)",
	},

	{ "<leader>cx", "<cmd>Trouble diagnostics toggle focus=false win.id=dock<cr>", desc = "Diagnostics (Trouble)" },
	{
		"<leader>cX",
		"<cmd>Trouble diagnostics toggle focus=false filter.buf=0 win.id=dock<cr>",
		desc = "Buffer Diagnostics (Trouble)",
	},

	-- Symbols / References
	{
		"<leader>ci",
		function()
			require("snacks.picker").lsp_incoming_calls()
		end,
		desc = "Incoming Calls (Snacks)",
	},
	{
		"<leader>co",
		function()
			require("snacks.picker").lsp_outgoing_calls()
		end,
		desc = "Outgoing Calls (Snacks)",
	},
	{ "<leader>cs", "<cmd>Trouble symbols toggle focus=false win.id=dock<cr>", desc = "Document Symbols (Trouble)" },
	{ "<leader>cl", "<cmd>Trouble lsp_bottom toggle<cr>", desc = "LSP References (Trouble)" },
	-- { "<leader>cq", "<cmd>Trouble qflist toggle<cr>", desc = "Quickfix (Trouble)" },

	-- ╭────────────────────────────────────────────────────╮
	-- │                     Code Tests (neotest)           │
	-- ╰────────────────────────────────────────────────────╯
	{ "<leader>t", icon = "", group = "Tests" },

	{
		"<leader>tt",
		function()
			local neotest = require("neotest")
			neotest.run.run()
			vim.schedule(neotest.summary.open)
		end,
		desc = "Run nearest test",
		mode = "n",
	},

	{
		"<leader>tf",
		function()
			local neotest = require("neotest")
			neotest.run.run(vim.fn.expand("%"))
			vim.schedule(neotest.summary.open)
		end,
		desc = "Run tests in file",
		mode = "n",
	},

	{
		"<leader>ta",
		function()
			local neotest = require("neotest")
			neotest.run.run({ suite = true })
			vim.schedule(neotest.summary.open)
		end,
		desc = "Run all tests",
		mode = "n",
	},

	{
		"<leader>tr",
		function()
			local neotest = require("neotest")
			neotest.run.run_last()
			vim.schedule(neotest.summary.open)
		end,
		desc = "Re-run last test",
		mode = "n",
	},

	{
		"<leader>td",
		function()
			local neotest = require("neotest")
			neotest.run.run({ strategy = "dap" })
		end,
		desc = "Debug nearest test",
		mode = "n",
	},
	{
		"<leader>ts",
		function()
			local neotest = require("neotest")
			neotest.summary.toggle()
		end,
		desc = "Toggle test summary",
		mode = "n",
	},
	{
		"<leader>to",
		function()
			local neotest = require("neotest")
			neotest.output.open({ enter = true })
		end,
		desc = "Show test output",
		mode = "n",
	},
	{
		"<leader>tO",
		function()
			local neotest = require("neotest")
			neotest.output_panel.toggle()
		end,
		desc = "Toggle output panel",
		mode = "n",
	},

	-- ───── Overseer (task runner) ─────
	{ "<leader>r", group = "Run / Tasks", icon = "" },
	{
		"<leader>ro",
		"<cmd>OverseerToggle<CR>",
		desc = "Toggle Overseer task list",
		mode = "n",
	},
	{
		"<leader>rr",
		"<cmd>OverseerRun<CR>",
		desc = "Run task (Overseer)",
		mode = "n",
	},
	{
		"<leader>rs",
		"<cmd>OverseerShell<CR>",
		desc = "Run shell command (Overseer)",
		mode = "n",
	},
	{
		"<leader>ra",
		"<cmd>OverseerTaskAction<CR>",
		desc = "Task action (Overseer)",
		mode = "n",
	},
	{
		"<leader>rR",
		function()
			local overseer = require("overseer")
			local tasks = overseer.list_tasks({
				sort = function(a, b)
					return a.id > b.id
				end,
			})
			if tasks[1] then
				overseer.run_action(tasks[1], "restart")
			end
		end,
		desc = "Restart last task (Overseer)",
		mode = "n",
	},

	-- ╭────────────────────────────────────────────────────╮
	-- │                       Xcode                        │
	-- ╰────────────────────────────────────────────────────╯

	{ "<leader>x", group = "Swift / Xcode" },
	{ "<leader>xX", "<cmd>XcodebuildPicker<cr>", desc = "Show Xcodebuild Actions", mode = "n" },
	{ "<leader>xf", "<cmd>XcodebuildProjectManager<cr>", desc = "Show Project Manager Actions", mode = "n" },

	-- Build / Run
	{ "<leader>xb", "<cmd>XcodebuildBuild<cr>", desc = "Build Project", mode = "n" },
	{ "<leader>xB", "<cmd>XcodebuildBuildForTesting<cr>", desc = "Build For Testing", mode = "n" },
	{ "<leader>xr", "<cmd>XcodebuildBuildRun<cr>", desc = "Build & Run Project", mode = "n" },

	-- Logs & Coverage
	{ "<leader>xl", "<cmd>XcodebuildToggleLogs<cr>", desc = "Toggle Xcodebuild Logs", mode = "n" },
	{ "<leader>xc", "<cmd>XcodebuildToggleCodeCoverage<cr>", desc = "Toggle Code Coverage", mode = "n" },
	{ "<leader>xC", "<cmd>XcodebuildShowCodeCoverageReport<cr>", desc = "Show Code Coverage Report", mode = "n" },

	-- Test Explorer & Snapshots & Tests
	{ "<leader>xt", group = "Tests" },
	{ "<leader>xtt", "<cmd>XcodebuildTest<cr>", desc = "Run Tests", mode = "n" },
	{ "<leader>xts", "<cmd>XcodebuildTestSelected<cr>", desc = "Run Selected Tests", mode = "v" },
	{ "<leader>xtT", "<cmd>XcodebuildTestClass<cr>", desc = "Run This Test Class", mode = "n" },

	{ "<leader>xte", "<cmd>XcodebuildTestExplorerToggle<cr>", desc = "Toggle Test Explorer", mode = "n" },
	{ "<leader>xts", "<cmd>XcodebuildFailingSnapshots<cr>", desc = "Show Failing Snapshots", mode = "n" },

	-- Device / Test Plan
	{ "<leader>xD", "<cmd>XcodebuildSelectDevice<cr>", desc = "Select Device", mode = "n" },
	{ "<leader>xP", "<cmd>XcodebuildSelectTestPlan<cr>", desc = "Select Test Plan", mode = "n" },

	{ "<leader>xd", group = "Debugger" },
	{
		"<leader>xdd",
		function()
			local xcodebuild = require("xcodebuild.integrations.dap")
			xcodebuild.build_and_debug()
		end,
		desc = "Build & Debug",
		mode = "n",
	},
	{
		"<leader>xdr",
		function()
			local xcodebuild = require("xcodebuild.integrations.dap")
			xcodebuild.debug_without_build()
		end,
		desc = "Debug Without Building",
		mode = "n",
	},
	{
		"<leader>xdt",
		function()
			local xcodebuild = require("xcodebuild.integrations.dap")
			xcodebuild.debug_tests()
		end,
		desc = "Debug Tests",
		mode = "n",
	},
	{
		"<leader>xdT",
		function()
			local xcodebuild = require("xcodebuild.integrations.dap")
			xcodebuild.debug_class_tests()
		end,
		desc = "Debug Class Tests",
		mode = "n",
	},
	{
		"<leader>xdb",
		function()
			local xcodebuild = require("xcodebuild.integrations.dap")
			xcodebuild.toggle_breakpoint()
		end,
		desc = "Toggle Breakpoint",
		mode = "n",
	},
	{
		"<leader>xdB",
		function()
			local xcodebuild = require("xcodebuild.integrations.dap")
			xcodebuild.toggle_message_breakpoint()
		end,
		desc = "Toggle Message Breakpoint",
		mode = "n",
	},
	{
		"<leader>xdx",
		function()
			local xcodebuild = require("xcodebuild.integrations.dap")
			xcodebuild.terminate_session()
			require("dap").listeners.after["event_terminated"]["me"]()
		end,
		desc = "Terminate Debugger",
		mode = "n",
	},

	-- ╭────────────────────────────────────────────────────╮
	-- │                     Debugger                       │
	-- ╰────────────────────────────────────────────────────╯
	-- See nvim.dap.lua
	{ "<leader>d", group = "Debugger" },

	-- ╭────────────────────────────────────────────────────╮
	-- │                       Git                          │
	-- ╰────────────────────────────────────────────────────╯
	{ "<leader>g", group = "Git" },
	{
		"<leader>gx",
		function()
			snacks.gitbrowse()
		end,
		desc = "Git Browse",
	},
	{
		"<leader>gG",
		function()
			snacks.lazygit()
		end,
		desc = ":Lazygit",
	},
	{
		"<leader>gg",
		function()
			require("neogit").open()
		end,
		desc = ":Neogit",
	},
	{
		"<leader>gl",
		function()
			require("neogit").action("log", "log_current", { "--graph", "--decorate" })()
		end,
		desc = "Git Log",
	},
	{
		"<leader>gS",
		function()
			snacks.picker.git_status()
		end,
		desc = "Git Status",
	},
	{
		"<leader>gc",
		function()
			require("neogit").open({ "commit" })
		end,
		desc = "Git Commit",
	},
	{
		"<leader>gs",
		function()
			require("gitsigns").stage_hunk()
		end,
		desc = "Stage/Unstage Hunk",
	},
	{
		"<leader>gs",
		function()
			require("gitsigns").stage_hunk({ vim.fn.line("."), vim.fn.line("v") })
		end,
		desc = "Stage/Unstage Selected Lines",
		mode = "x",
	},
	{
		"<leader>gA",
		function()
			require("gitsigns").stage_buffer()
		end,
		desc = "Stage File",
	},
	{
		"<leader>gU",
		function()
			require("gitsigns").reset_buffer_index()
		end,
		desc = "Unstage File",
	},
	{
		"<leader>gb",
		function()
			local gitsigns = require("gitsigns")
			gitsigns.blame_line({ full = true })
		end,
		desc = "Git Blame Line",
	},
	{
		"<leader>gp",
		function()
			local gitsigns = require("gitsigns")
			gitsigns.preview_hunk()
		end,
		desc = "Preview Hunk",
	},
	{
		"<leader>gr",
		function()
			local gitsigns = require("gitsigns")
			gitsigns.reset_hunk()
		end,
		desc = "Reset Hunk",
	},
	{
		"[h",
		function()
			local gitsigns = require("gitsigns")
			gitsigns.nav_hunk("prev", { target = "all" })
		end,
		desc = "Git Previous Hunk",
	},
	{
		"]h",
		function()
			local gitsigns = require("gitsigns")
			gitsigns.nav_hunk("next", { target = "all" })
		end,
		desc = "Git Next Hunk",
	},
	{
		"<leader>gB",
		function()
			vim.cmd("Gitsigns blame")
			vim.cmd("wincmd p")
		end,
		desc = "Git Blame (panel, refocus)",
	},

	-- Diffview / CodeDiff
	{
		"<leader>gd",
		function()
			if vim.g.use_codediff then
				vim.cmd("CodeDiff")
			else
				vim.cmd("DiffviewOpen")
			end
		end,
		desc = "Open Diff",
	},
	{
		"<leader>gD",
		"<cmd>GitOriginDiff<cr>",
		desc = "Diff vs origin branch",
	},
	{
		"<leader>gH",
		function()
			if vim.g.use_codediff then
				vim.cmd("CodeDiff history")
			else
				vim.cmd("DiffviewFileHistory")
			end
		end,
		desc = "Repo History",
	},
	{
		"<leader>gh",
		function()
			if vim.g.use_codediff then
				vim.cmd("CodeDiff history %")
			else
				vim.cmd("DiffviewFileHistory %")
			end
		end,
		desc = "File History",
	},

	-- ╭────────────────────────────────────────────────────╮
	-- │                     Notes                          │
	-- ╰────────────────────────────────────────────────────╯
	{ "<leader>n", group = "Notes", icon = "󰠮" },

	{ "<leader>nw", "<cmd>Obsidian workspace<CR>", desc = "Switch workspace" },
	{ "<leader>nn", "<cmd>Obsidian new<CR>", desc = "New note" },
	{ "<leader>nt", "<cmd>Obsidian tags<CR>", desc = "Tags" },
	{ "<leader>no", "<cmd>Obsidian open<CR>", desc = "Open in Obsidian app" },
	{ "<leader>nl", "<cmd>Obsidian dailies<CR>", desc = "Daily list" },
	{ "<leader>nf", "<cmd>Obsidian quick_switch<CR>", desc = "Find note" },
	{ "<leader>ng", "<cmd>Obsidian search<CR>", desc = "Search notes" },

	-- ╭────────────────────────────────────────────────────╮
	-- │                     Snacks / Utils                 │
	-- ╰────────────────────────────────────────────────────╯
	{ "<leader>s", icon = "", group = "Snacks / Utils" },

	{
		"<leader>sd",
		function()
			if snacks.dim.enabled then
				snacks.dim.disable()
			else
				snacks.dim.enable()
			end
		end,
		desc = "Dim",
	},
	{
		"<leader>sz",
		function()
			snacks.zen()
		end,
		desc = "Dim",
	},
	{
		"<leader>sa",
		function()
			snacks.picker.autocmds()
		end,
		desc = "Autocmds",
	},
	{
		"<leader>sC",
		function()
			snacks.picker.command_history()
		end,
		desc = "Command History",
	},
	{
		"<leader>sc",
		function()
			snacks.picker.commands()
		end,
		desc = "Commands",
	},

	{
		"<leader>si",
		function()
			snacks.picker.icons()
		end,
		desc = "Icons",
	},
	{
		"<leader>sM",
		function()
			snacks.picker.man()
		end,
		desc = "Man Pages",
	},

	{
		"<leader>su",
		function()
			snacks.picker.undo()
		end,
		desc = "Undo History",
	},

	{
		"<leader>st",
		function()
			snacks.terminal.toggle()
		end,
		desc = "Floating Terminal",
	},

	{
		"<leader>s.",
		function()
			local default

			local base = { "markdown", "lua", "sql", "bash", "json" }
			local choices = { default }
			for _, ft in ipairs(base) do
				if ft ~= default then
					table.insert(choices, ft)
				end
			end

			vim.ui.select(choices, {
				prompt = "Scratch filetype:",
				format_item = function(item)
					if item == default then
						return item .. " (default)"
					end
					return item
				end,
			}, function(choice)
				if choice then
					snacks.scratch({ ft = choice })
				end
			end)
		end,
		desc = "Toggle Scratch Buffer",
	},

	{
		"<leader>sS",
		function()
			snacks.scratch.select()
		end,
		desc = "Select Scratch Buffer",
	},
})
