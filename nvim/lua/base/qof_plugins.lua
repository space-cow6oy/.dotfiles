-- markdown
vim.pack.add({ 'https://github.com/meanderingprogrammer/render-markdown.nvim' })
require('render-markdown').setup({})

-- AUTOPAIRS
-- vim.pack.add({"https://github.com/windwp/nvim-autopairs"})
-- autopairs = require("nvim-autopairs")
-- autopairs.setup()
vim.pack.add({ 'https://github.com/nvim-mini/mini.pairs' })
require('mini.pairs').setup()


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

-- align
vim.pack.add({"https://github.com/nvim-mini/mini.align"})
require("mini.align").setup({})

-- splitjoin
vim.pack.add({"https://github.com/nvim-mini/mini.splitjoin"})
require("mini.splitjoin").setup({})

-- trailspace
vim.pack.add({"https://github.com/nvim-mini/mini.trailspace"})
require("mini.trailspace").setup()


vim.pack.add({"https://github.com/chrisgrieser/nvim-spider"})

local spider = require("spider")
spider.setup()

local modes = { "n", "o", "x" }
local motions = { "w", "e", "b" }

-- Основные маппинги Spider
for _, motion in ipairs(motions) do
    vim.keymap.set(
        modes,
        motion,
        "<cmd>lua require('spider').motion('" .. motion .. "')<CR>"
    )
end

-- Возвращаем стандартные Vim-маршруты
local function disable_spider(buf)
    for _, motion in ipairs(motions) do
        vim.keymap.set(modes, motion, motion, {
            buffer = buf,
            remap = false,
        })
    end
end

-- Markdown
vim.api.nvim_create_autocmd("FileType", {
    pattern = "markdown",
    callback = function(ev)
        disable_spider(ev.buf)
    end,
})

-- Terminal
vim.api.nvim_create_autocmd("TermOpen", {
    callback = function(ev)
        disable_spider(ev.buf)
    end,
})

vim.pack.add({ 'https://github.com/nvim-mini/mini.cmdline' })
require('mini.cmdline').setup()

-- vim.pack.add({ 'https://github.com/nvim-mini/mini.cursorword' })
-- require('mini.cursorword').setup()

vim.pack.add({ 'https://github.com/nvim-mini/mini.statusline' })
require('mini.statusline').setup()

vim.pack.add({ 'https://github.com/nvim-mini/mini.statuscolumn' })
require('mini.statuscolumn').setup()

vim.pack.add({ 'https://github.com/nvim-mini/mini.starter' })
require('mini.starter').setup()

vim.pack.add({ 'https://github.com/nvim-mini/mini.diff' })
require('mini.diff').setup()
