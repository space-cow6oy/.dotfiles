vim.pack.add({ 'https://github.com/nvim-mini/mini.sessions' })
require('mini.sessions').setup({})


vim.keymap.set('n', '<leader>tt', "<cmd>:lua MiniSessions.select()<cr>", {
  desc = 'Select session (mini.sessions)',
})
