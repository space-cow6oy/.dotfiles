vim.pack.add({"https://github.com/nvim-mini/mini.pick"})
require('mini.pick').setup({
	mappings = {
		move_down = '<M-j>',
		move_up   = '<M-k>',
		choose    = '<M-l>',
		stop      = '<M-h>',
	},
	window = {
		config = function()
			local width = math.floor(vim.o.columns * 0.90)

			return {
				width = width,
				col = 0
				-- col = math.floor((vim.o.columns - width) / 2),
			}

		end,
	},
})

vim.pack.add({ 'https://github.com/nvim-mini/mini.extra' })
require('mini.extra').setup()
