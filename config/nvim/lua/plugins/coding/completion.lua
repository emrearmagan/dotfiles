return {
	-- nvim-cmp for autocompletion
	{
		"hrsh7th/nvim-cmp",
		enabled = false,
		event = { "InsertEnter", "CmdlineEnter" },
		dependencies = {
			"hrsh7th/cmp-nvim-lsp", -- Connects nvim-cmp with LSP
			"hrsh7th/cmp-buffer", -- Autocomplete from open buffers
			"hrsh7th/cmp-path", -- Autocomplete file paths
			"hrsh7th/cmp-cmdline", -- Cmdline completion sources
			"L3MON4D3/LuaSnip", -- snippet engine
			"saadparwaiz1/cmp_luasnip", -- for autocompletion
			"rafamadriz/friendly-snippets", -- useful snippets
			"onsails/lspkind.nvim", -- vs-code like pictograms
			"kristijanhusak/vim-dadbod-completion", -- DB completion source for nvim-cmp
			"folke/lazydev.nvim", -- Neovim API completions
		},
		config = function()
			local cmp = require("cmp")
			local luasnip = require("luasnip")
			local lspkind = require("lspkind")

			cmp.register_source("filemention", require("config.my.filemention").new())

			cmp.setup({
				preselect = cmp.PreselectMode.None, -- do not preselect any item
				completion = {
					completeopt = "menu,menuone,preview,noselect",
				},
				snippet = { -- configure how nvim-cmp interacts with snippet engine
					expand = function(args)
						luasnip.lsp_expand(args.body)
					end,
				},

				mapping = cmp.mapping.preset.insert({
					["<C-Space>"] = cmp.mapping.complete(),
					["<CR>"] = cmp.mapping.confirm({ select = false }),
					["<C-j>"] = cmp.mapping.select_next_item(),
					["<C-k>"] = cmp.mapping.select_prev_item(),

					-- scroll completion docs
					["<C-f>"] = cmp.mapping.scroll_docs(4),
					["<C-b>"] = cmp.mapping.scroll_docs(-4),

					-- Snippet navigation with Tab / Shift-Tab
					["<Tab>"] = cmp.mapping(function(fallback)
						if luasnip.jumpable(1) and luasnip.locally_jumpable(1) then
							luasnip.jump(1)
						elseif cmp.visible() then
							cmp.select_next_item()
						else
							fallback()
						end
					end, { "i", "s" }),

					["<S-Tab>"] = cmp.mapping(function(fallback)
						if luasnip.jumpable(-1) then
							luasnip.jump(-1)
						elseif cmp.visible() then
							cmp.select_prev_item()
						else
							fallback()
						end
					end, { "i", "s" }),
				}),

				-- sources for autocompletion
				sources = cmp.config.sources({
					{ name = "lazydev", group_index = 0 }, -- doesnt seems to work always
					{ name = "nvim_lsp" },
					{ name = "luasnip" }, -- snippets
					-- INFO: Seems annoying at the moment, so disabled for now
					-- { name = "buffer" }, -- text within current buffer
					{ name = "vim-dadbod-completion" },
					{ name = "path" }, -- file system paths
					{ name = "filemention" }, -- @path/to/file in prose buffers
				}),

				-- configure lspkind for vs-code like pictograms in completion menu
				window = {
					completion = cmp.config.window.bordered({
						border = "rounded",
						winhighlight = "Normal:Pmenu,FloatBorder:PmenuBorder,CursorLine:PmenuSel,Search:None",
					}),
					documentation = cmp.config.window.bordered({
						border = "rounded",
						-- max_width = 60,
						-- max_height = 12,
						winhighlight = "Normal:Pmenu,FloatBorder:PmenuBorder,Search:None",
					}),
				},
				formatting = {
					format = lspkind.cmp_format({
						maxwidth = 50,
						ellipsis_char = "...",
					}),
				},
			})

			-- Cmdline completion for ":" commands and "/" search.
			cmp.setup.cmdline(":", {
				mapping = cmp.mapping.preset.cmdline(),
				sources = cmp.config.sources({
					{ name = "path" },
				}, {
					{ name = "cmdline" },
				}),
			})

			cmp.setup.cmdline({ "/", "?" }, {
				mapping = cmp.mapping.preset.cmdline(),
				sources = {
					{ name = "buffer" },
				},
			})
		end,
	},

	-- Snippet engine, used by both completion plugins
	{
		"L3MON4D3/LuaSnip",
		lazy = true,
		dependencies = { "rafamadriz/friendly-snippets" }, -- useful snippets
		config = function()
			local luasnip = require("luasnip")
			local ls_types = require("luasnip.util.types")

			vim.api.nvim_set_hl(0, "LuasnipInsertNodeActive", { link = "Comment" })
			vim.api.nvim_set_hl(0, "LuasnipChoiceNodeActive", { link = "Comment" })
			luasnip.config.setup({
				ext_opts = {
					[ls_types.insertNode] = {
						active = { hl_group = "LuasnipInsertNodeActive" },
					},
					[ls_types.choiceNode] = {
						active = { hl_group = "LuasnipChoiceNodeActive" },
					},
				},
			})

			-- loads vscode style snippets from installed plugins (e.g. friendly-snippets)
			require("luasnip.loaders.from_vscode").lazy_load()
		end,
	},

	-- blink.cmp for autocompletion
	{
		"saghen/blink.cmp",
		version = "1.*", -- release tags come with the prebuilt fuzzy matcher
		event = { "InsertEnter", "CmdlineEnter" },
		dependencies = {
			"L3MON4D3/LuaSnip", -- snippet engine
			"kristijanhusak/vim-dadbod-completion", -- DB completion source
			"folke/lazydev.nvim", -- Neovim API completions
		},
		---@module 'blink.cmp'
		---@type blink.cmp.Config
		opts = {
			keymap = {
				preset = "none",
				["<C-Space>"] = { "show", "show_documentation", "hide_documentation" },
				["<CR>"] = { "accept", "fallback" },
				["<C-y>"] = { "accept", "fallback" },
				["<C-e>"] = { "hide", "fallback" },
				["<C-j>"] = { "select_next", "fallback" },
				["<C-k>"] = { "select_prev", "fallback" },
				["<C-n>"] = { "select_next", "fallback" },
				["<C-p>"] = { "select_prev", "fallback" },

				-- scroll completion docs
				["<C-f>"] = { "scroll_documentation_down", "fallback" },
				["<C-b>"] = { "scroll_documentation_up", "fallback" },

				-- Snippet navigation with Tab / Shift-Tab
				["<Tab>"] = { "snippet_forward", "select_next", "fallback" },
				["<S-Tab>"] = { "snippet_backward", "select_prev", "fallback" },
			},

			snippets = { preset = "luasnip" },

			completion = {
				list = { selection = { preselect = false } }, -- do not preselect any item
				menu = { border = "rounded" },
				documentation = { auto_show = true, window = { border = "rounded" } },
			},

			cmdline = {
				completion = {
					list = { selection = { preselect = false } },
					menu = { auto_show = true, draw = { columns = { { "label" } } } },
				},
			},

			-- sources for autocompletion
			sources = {
				default = { "lazydev", "lsp", "snippets", "dadbod", "path", "filemention" },
				providers = {
					lazydev = { name = "LazyDev", module = "lazydev.integrations.blink", score_offset = 100 },
					dadbod = { name = "Dadbod", module = "vim_dadbod_completion.blink" },
					filemention = { name = "filemention", module = "config.my.filemention" }, -- @path/to/file in prose buffers
				},
			},
		},
	},
}
