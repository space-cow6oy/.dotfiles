-- markdown
vim.pack.add({ 'https://github.com/meanderingprogrammer/render-markdown.nvim' })
require('render-markdown').setup({})

-- AUTOPAIRS
vim.pack.add({"https://github.com/windwp/nvim-autopairs"})
autopairs = require("nvim-autopairs")
autopairs.setup()

-- TABOUT
vim.pack.add({"https://github.com/kawre/neotab.nvim"})
tabout = require("neotab")
tabout.setup({
	event = "InsertEnter",
	opts = {
		-- configuration goes here
	},
})

-- indent
vim.pack.add({ 'https://github.com/nvim-mini/mini.indentscope' })
require('mini.indentscope').setup()

-- MINI ICONS
vim.pack.add({"https://github.com/nvim-mini/mini.icons"})
icons = require("mini.icons")
icons.setup()

-- jump
vim.pack.add({ 'https://github.com/nvim-mini/mini.jump2d' })
require('mini.jump2d').setup({
	 mappings = {
		start_jumping = '<leader>j',
	 },
 })

-- -- SPIDER !!! сконфигурировать чтобы НЕ работал в маркдаун файлах и в
-- терминале, в остальных буферах работал
-- vim.pack.add({"https://github.com/chrisgrieser/nvim-spider"})
-- spider = require("spider")
-- spider.setup()
--
-- vim.keymap.set({ "n", "o", "x" }, "w", "<cmd>lua require('spider').motion('w')<CR>")
-- vim.keymap.set({ "n", "o", "x" }, "e", "<cmd>lua require('spider').motion('e')<CR>")
-- vim.keymap.set({ "n", "o", "x" }, "b", "<cmd>lua require('spider').motion('b')<CR>")

-- align
vim.pack.add({"https://github.com/nvim-mini/mini.align"})
require("mini.align").setup({})

-- splitjoin
vim.pack.add({"https://github.com/nvim-mini/mini.splitjoin"})
require("mini.splitjoin").setup({})

-- trailspace
vim.pack.add({"https://github.com/nvim-mini/mini.trailspace"})
require("mini.trailspace").setup()
