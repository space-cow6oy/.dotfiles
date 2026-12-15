vim.pack.add({ 'https://github.com/nvim-lua/plenary.nvim' })
require('plenary')
vim.pack.add({"https://github.com/sindrets/diffview.nvim"})
vim.pack.add({ 'https://github.com/neogitorg/neogit' })


require("neogit").setup({
	integrations = {
		diffview = true,
	},
	status = {
		recent_commit_count = 10,
	},
	sections = {
		unpulled_upstream = {
				folded = true,
				hidden = false,
		},

		unmerged_upstream = {
				folded = true,
				hidden = false,
		},

		recent = {
				folded = true,
				hidden = false,
		},
	},
	mappings = {
		status = {
			 ["<tab>"] = false,
			 ["<cr>"] = false,					
			 ["gf"] = "GoToFile",					
			 ["l"] = false,					
			 ["l"] = "Toggle",					
			 ["h"] = false,					
			 ["h"] = "Toggle",					
		},
		popup = {
			 ["l"] = false,					
			 ["L"] = false,
			 ["<leader>l"] = "LogPopup"
		},
	}
})

