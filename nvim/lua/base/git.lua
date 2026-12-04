vim.pack.add({ 'https://github.com/nvim-lua/plenary.nvim' })
require('plenary')
vim.pack.add({ 'https://github.com/neogitorg/neogit' })

require("neogit").setup({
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
				},
		}
})

