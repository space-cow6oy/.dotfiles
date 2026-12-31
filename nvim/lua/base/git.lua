vim.pack.add({ 'https://github.com/nvim-mini/mini-git' })
require('mini.git').setup({
  command = {
    split = 'horizontal',
  },
})

vim.api.nvim_create_autocmd('User', {
  pattern = 'MiniGitCommandSplit',
  callback = function(event)
    local data = event.data
    local win = data.win_stdout
    local source = data.win_source

    if not vim.api.nvim_win_is_valid(win) then return end
    if not vim.api.nvim_win_is_valid(source) then return end

    -- Общая высота двух окон до изменения
    local total =
      vim.api.nvim_win_get_height(win)
      + vim.api.nvim_win_get_height(source)

    -- Оставляем исходному окну минимум 3 строки
    local height = math.min(
      math.floor(total * 0.99),
      total-- - 3
    )

    vim.api.nvim_win_set_height(win, math.max(1, height))
  end,
})

vim.keymap.set('n', '<leader>gt', "<cmd>Pick git_files scope='untracked'<cr>", {
  desc = 'Git untracked files (mini.pick)',
})
vim.keymap.set('n', '<leader>gu', "<cmd>:Pick git_hunks scope='unstaged'<cr>", {
  desc = 'Git unstaged hunks (mini.pick)',
})
vim.keymap.set('n', '<leader>gs', "<cmd>:Pick git_hunks scope='staged'<cr>", {
  desc = 'Git staged hunks (mini.pick)',
})

vim.keymap.set('n', '<leader>gd', "<cmd>:lua MiniDiff.toggle_overlay()<cr>", {
  desc = 'Git diff overlay (mini.diff)',
})


-- local function git_output(cwd, args)
--   local result = vim.system(
--     vim.list_extend({ 'git' }, args),
--     { cwd = cwd, text = true }
--   ):wait()
--
--   if result.code ~= 0 then
--     return nil, result.stderr
--   end
--
--   return result.stdout
-- end
--
-- local function read_blob(cwd, revision)
--   local result = vim.system(
--     { 'git', 'cat-file', 'blob', revision },
--     { cwd = cwd, text = true }
--   ):wait()
--
--   if result.code ~= 0 then
--     return nil, result.stderr
--   end
--
--   local content = result.stdout or ''
--
--   if content:find('\0', 1, true) then
--     return nil, 'binary'
--   end
--
--   return content
-- end
--
-- local function make_diff_buffer(label, path, content)
--   local buf = vim.api.nvim_create_buf(false, true)
--
--   local is_dos = content:find('\r\n', 1, true) ~= nil
--   content = content:gsub('\r\n', '\n')
--
--   local has_eol = content:sub(-1) == '\n'
--   local lines = vim.split(content, '\n', { plain = true })
--
--   if has_eol then
--     table.remove(lines)
--   end
--
--   if #lines == 0 then
--     lines = { '' }
--   end
--
--   vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
--
--   vim.api.nvim_buf_set_name(
--     buf,
--     string.format('git-review://%s/%s/%d', label, path, buf)
--   )
--
--   vim.bo[buf].buftype = 'nofile'
--   vim.bo[buf].bufhidden = 'hide'
--   vim.bo[buf].swapfile = false
--   vim.bo[buf].filetype = vim.filetype.match({ filename = path }) or ''
--   vim.bo[buf].fileformat = is_dos and 'dos' or 'unix'
--   vim.bo[buf].endofline = has_eol
--   vim.bo[buf].modifiable = false
--
--   return buf
-- end
--
-- local function open_staged_diff(root, item)
--   local path = item.path
--
--   -- HEAD = before staging
--   local head, head_err = read_blob(root, 'HEAD:' .. path)
--
--   -- Index = staged version
--   local index, index_err = read_blob(root, ':' .. path)
--
--   if head_err == 'binary' or index_err == 'binary' then
--     return vim.notify(
--       'Binary files cannot be opened in native diff',
--       vim.log.levels.WARN
--     )
--   end
--
--   if head == nil and index == nil then
--     return vim.notify(
--       'Could not read either file version',
--       vim.log.levels.ERROR
--     )
--   end
--
--   -- Empty buffer for added/deleted files.
--   head = head or ''
--   index = index or ''
--
--   local ft = vim.filetype.match({ filename = path }) or ''
--
--   vim.cmd('tabnew')
--
--   -- Top: HEAD
--   local head_buf = make_diff_buffer('HEAD', path, head)
--   local head_win = vim.api.nvim_get_current_win()
--   vim.api.nvim_win_set_buf(head_win, head_buf)
--
--   -- Bottom: Index
--   vim.cmd('belowright split')
--
--   local index_buf = make_diff_buffer('INDEX', path, index)
--   local index_win = vim.api.nvim_get_current_win()
--   vim.api.nvim_win_set_buf(index_win, index_buf)
--
--   -- Native Neovim diff.
--   vim.api.nvim_win_call(head_win, function()
--     vim.cmd('diffthis')
--   end)
--
--   vim.api.nvim_win_call(index_win, function()
--     vim.cmd('diffthis')
--   end)
--
--   -- Jump to selected staged hunk.
--   local lnum = math.max(1, item.lnum or 1)
--   lnum = math.min(lnum, vim.api.nvim_buf_line_count(index_buf))
--
--   vim.api.nvim_win_set_cursor(index_win, { lnum, 0 })
-- end
--
-- -- Show original hunk numbers in MiniPick.
-- local function show_numbered_hunks(buf_id, items_to_show, query)
--   local matches = MiniPick.get_picker_matches() or {}
--   local shown_inds = matches.shown_inds or {}
--
--   local all_items = MiniPick.get_picker_items() or {}
--   local width = #tostring(math.max(#all_items, 1))
--
--   local numbered_items = {}
--
--   for i, item in ipairs(items_to_show) do
--     local copy = vim.tbl_extend('force', {}, item)
--     local number = shown_inds[i] or i
--
--     copy.text = string.format(
--       '%' .. width .. 'd │ %s',
--       number,
--       item.text or ''
--     )
--
--     numbered_items[i] = copy
--   end
--
--   MiniPick.default_show(
--     buf_id,
--     numbered_items,
--     query,
--     { show_icons = true }
--   )
-- end
--
-- -- Numeric-only query selects hunk by its original list number.
-- -- All other queries use standard MiniPick fuzzy matching.
-- local function match_hunks_by_number(stritems, inds, query)
--   local prompt = table.concat(query)
--
--   if prompt:match('^%d+$') then
--     local index = tonumber(prompt)
--
--     if index and index >= 1 and index <= #stritems then
--       return { index }
--     end
--
--     return {}
--   end
--
--   return MiniPick.default_match(stritems, inds, query)
-- end
--
-- -- Override only the staged picker.
-- MiniPick.registry.git_hunks = function(local_opts, opts)
--   local_opts = local_opts or {}
--
--   if local_opts.scope ~= 'staged' then
--     return MiniExtra.pickers.git_hunks(local_opts, opts)
--   end
--
--   local root = vim.trim(
--     git_output(vim.fn.getcwd(), {
--       'rev-parse',
--       '--show-toplevel',
--     }) or vim.fn.getcwd()
--   )
--
--   local picker_opts = vim.tbl_deep_extend('force', opts or {}, {
--     source = {
--       show = show_numbered_hunks,
--       match = match_hunks_by_number,
--
--       choose = function(item)
--         vim.schedule(function()
--           open_staged_diff(root, item)
--         end)
--       end,
--     },
--   })
--
--   return MiniExtra.pickers.git_hunks(local_opts, picker_opts)
-- end

-- :lua MiniGit.show_diff_source({ target = 'both', split = 'tab' })
-- :windo diffthis
-- :wincmd J

-- workflow
-- !коммит в ветку
-- А - получаем изменения из удаленного репозитория и делаем их ревью
-- 1. git fetch --all --prune
-- 2. git diff HEAD...@{upstream} (diff ремоута с последним общим коммитом) -
-- чтобы понять что было добавлено в удаленную ветку с момента пока я занимался локальной разработкой

-- Б - добавляем новые созданные файлы либо для коммита либо в .gitignore
-- 3. git ls-files --others --exclude-standard(untracked) - чтобы не пропустить какие-то файлы
-- 4. git add --file (добавляю untracked файлы) \ add to .gitignore
-- П.С. я считаю что если файл новый абсолютно - то он должен быть полностью добавлен
-- а не отдельные ханки

-- В - Подготовка нового коммита
-- 5. git diff - чтобы посмотреть изменения которые еще не в staged но я возможно хочу
-- чтобы они там оказались
-- 6. git add (some-hunk or file) - добавляю то что я захотел чтобы попало в коммит
-- 7. git diff --staged - ревью последних изменений которые попадут в коммит
-- по сравнению с коммитом до этих изменений
-- 8. git commit
-- git status

-- Г - Ревью того, что я хочу запушить
-- 9. git diff @{upstream}...HEAD
-- (ревью всех локальных изменений из всех локальных коммитов по сравнению с
-- тем откуда мы изначально ответвлились

-- Д - подготовка к пушу (возможному конфликту)
-- git fetch --all --prune
-- git status
-- git merge-tree --write-tree --name-only HEAD @{upstream} -
-- проверяем будет ли конфлик при мердже

-- Е - если произошел конфликт
-- 11. git merge --no-commit --no-ff @{upstream}
-- :Git status
-- :Git diff --name-only --diff-filter=U - идем только в те файлы где нет автоматеческого
-- мерджа и там конфликт
-- git config --global merge.conflictStyle zdiff3 (просто конфигурация)
-- Разрешаем конфликт прямо в файле
-- 12 :Git add -- thoughts/business.md - Теперь добавляем разрешённый файл в Index:
-- :Git diff --name-only --diff-filter=U - проверяем следующие файлы в которых конфликт
-- до тех пор пока они есть
-- git status
-- :Git diff --check - проверяем нет ли мусора
-- :Git diff --cached - теперь наконец видим то, что будет после разрешенного конфликта
-- :Git merge --continue - создается мердж коммит
-- 13. git diff @{u} HEAD  - проверка того, что реально будет на сервере
-- 14. git push
