-- Clipboard
-- vim.opt.clipboard = "unnamedplus"
vim.opt.clipboard:append("unnamedplus")
vim.g.clipboard = {
  name = 'gpaste',
  copy = {
    ['+'] = { 'gpaste-client', 'add'},
    ['*'] = { 'gpaste-client', 'add' },
  },
  paste = {
    ['+'] = { 'gpaste-client', 'get', '0', '--use-index' },
    ['*'] = { 'gpaste-client', 'get', '0', '--use-index' },
  },
  cache_enabled = true
}
