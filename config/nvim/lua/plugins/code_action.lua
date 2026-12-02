return {
	{
		-- 標準のCode Actionも、既存のSnacksで検索付きfloatingにする。
		-- LSP側のキー設定や処理は変えず、vim.ui.selectだけを共通化する。
		"folke/snacks.nvim",
		lazy = false,
		priority = 1000,
		opts = {
			picker = {
				enabled = true,
				ui_select = true,
				sources = {
					select = {
						win = {
							input = {
								keys = { ["<Esc>"] = { "cancel", mode = { "n", "i" } } },
							},
						},
					},
				},
			},
		},
	},
	{

		"aznhe21/actions-preview.nvim",
		keys = {
			{
				"ga",
				"<cmd>lua require('actions-preview').code_actions()<cr>",
				mode = { "v", "n" },
				desc = "Code Actions Preview",
			},
		},
	},
	{
		"thinca/vim-qfreplace",
	},
}
