return {
	"kylechui/nvim-surround",
	event = "VeryLazy",
	init = function()
		-- Turn off the default keymappings
		vim.g.nvim_surround_no_normal_mappings = true
		vim.g.nvim_surround_no_visual_mappings = true
	end,
	config = function()
		require("nvim-surround").setup({
			-- Configuration here, or leave empty to use defaults

			-- Normal mode:
			--   ga<motion><char>   → add surround
			--   gas<char>          → add surround around current line
			--   gA<motion><char>   → add surround on new lines
			--   gAS<char>          → add surround around current line, on new lines
			--   ds<char>           → delete surround
			--   cs<from><to>       → change surround
			--
			-- Visual mode:
			--   ga<char>           → add surround around selection
			--   gA<char>           → add surround around selection, on new lines
			--
			-- Insert mode:
			--   <C-g>s<char>       → add surround to previous text
			--   <C-g>S<char>       → add surround on new line
			--
			--
			--       Old text                    Command         New text
			--------------------------------------------------------------------------------
			-- surr*ound_words             gaiw)           (surround_words)
			-- surr*ound_words             gaiw(           ( surround_words )
			-- *make strings               ga$"            "make strings"
			-- [delete ar*ound me!]        ds]             delete around me!
			-- remove <b>HTML t*ags</b>    dst             remove HTML tags
			-- 'change quot*es'            cs'"            "change quotes"
			-- <b>or tag* types</b>        csth1<CR>       <h1>or tag types</h1>
			-- delete(functi*on calls)     dsf             function calls
		})

		local map = vim.keymap.set
		map("n", "ga", "<Plug>(nvim-surround-normal)", { desc = "Add a surrounding pair around a motion" })
		map("n", "gas", "<Plug>(nvim-surround-normal-cur)", { desc = "Add a surrounding pair around the current line" })
		map(
			"n",
			"gA",
			"<Plug>(nvim-surround-normal-line)",
			{ desc = "Add a surrounding pair around a motion, on new lines" }
		)
		map(
			"n",
			"gAS",
			"<Plug>(nvim-surround-normal-cur-line)",
			{ desc = "Add a surrounding pair around the current line, on new lines" }
		)
		map("n", "ds", "<Plug>(nvim-surround-delete)", { desc = "Delete a surrounding pair" })
		map("n", "cs", "<Plug>(nvim-surround-change)", { desc = "Change a surrounding pair" })
		map(
			"n",
			"cS",
			"<Plug>(nvim-surround-change-line)",
			{ desc = "Change a surrounding pair, putting replacements on new lines" }
		)
		map("x", "ga", "<Plug>(nvim-surround-visual)", { desc = "Add a surrounding pair around a visual selection" })
		map(
			"x",
			"gA",
			"<Plug>(nvim-surround-visual-line)",
			{ desc = "Add a surrounding pair around a visual selection, on new lines" }
		)
	end,
}
