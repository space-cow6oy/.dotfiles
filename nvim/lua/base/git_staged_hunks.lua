-- Staged hunk review for mini.pick + mini.extra.
-- Usage: require('config.git_staged_hunks').setup()

local M = {}

local function git_output(cwd, args)
  local result = vim.system(
    vim.list_extend({ 'git' }, args),
    { cwd = cwd, text = true }
  ):wait()

  if result.code ~= 0 then
    return nil, result.stderr
  end

  return result.stdout
end

local function read_blob(cwd, revision)
  local result = vim.system(
    { 'git', 'cat-file', 'blob', revision },
    { cwd = cwd, text = true }
  ):wait()

  if result.code ~= 0 then
    return nil, result.stderr
  end

  local content = result.stdout or ''

  if content:find('\0', 1, true) then
    return nil, 'binary'
  end

  return content
end

local function make_diff_buffer(label, path, content)
  local buf = vim.api.nvim_create_buf(false, true)

  local is_dos = content:find('\r\n', 1, true) ~= nil
  content = content:gsub('\r\n', '\n')

  local has_eol = content:sub(-1) == '\n'
  local lines = vim.split(content, '\n', { plain = true })

  if has_eol then
    table.remove(lines)
  end

  if #lines == 0 then
    lines = { '' }
  end

  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)

  vim.api.nvim_buf_set_name(
    buf,
    string.format('git-review://%s/%s/%d', label, path, buf)
  )

  vim.bo[buf].buftype = 'nofile'
  vim.bo[buf].bufhidden = 'hide'
  vim.bo[buf].swapfile = false
  vim.bo[buf].filetype = vim.filetype.match({ filename = path }) or ''
  vim.bo[buf].fileformat = is_dos and 'dos' or 'unix'
  vim.bo[buf].endofline = has_eol
  vim.bo[buf].modifiable = false

  return buf
end

local function open_staged_diff(root, item)
  local path = item.path

  -- HEAD = before staging
  local head, head_err = read_blob(root, 'HEAD:' .. path)

  -- Index = staged version
  local index, index_err = read_blob(root, ':' .. path)

  if head_err == 'binary' or index_err == 'binary' then
    return vim.notify(
      'Binary files cannot be opened in native diff',
      vim.log.levels.WARN
    )
  end

  if head == nil and index == nil then
    return vim.notify(
      'Could not read either file version',
      vim.log.levels.ERROR
    )
  end

  -- Empty buffer for added/deleted files.
  head = head or ''
  index = index or ''

  vim.cmd('tabnew')

  -- Top: HEAD
  local head_buf = make_diff_buffer('HEAD', path, head)
  local head_win = vim.api.nvim_get_current_win()
  vim.api.nvim_win_set_buf(head_win, head_buf)

  -- Bottom: Index
  vim.cmd('belowright split')

  local index_buf = make_diff_buffer('INDEX', path, index)
  local index_win = vim.api.nvim_get_current_win()
  vim.api.nvim_win_set_buf(index_win, index_buf)

  -- Native Neovim diff.
  vim.api.nvim_win_call(head_win, function()
    vim.cmd('diffthis')
  end)

  vim.api.nvim_win_call(index_win, function()
    vim.cmd('diffthis')
  end)

  -- Jump to selected staged hunk.
  local lnum = math.max(1, item.lnum or 1)
  lnum = math.min(lnum, vim.api.nvim_buf_line_count(index_buf))

  vim.api.nvim_win_set_cursor(index_win, { lnum, 0 })
end

-- Show original hunk numbers in MiniPick.
local function show_numbered_hunks(buf_id, items_to_show, query)
  local matches = MiniPick.get_picker_matches() or {}
  local shown_inds = matches.shown_inds or {}

  local all_items = MiniPick.get_picker_items() or {}
  local width = #tostring(math.max(#all_items, 1))

  local numbered_items = {}

  for i, item in ipairs(items_to_show) do
    local copy = vim.tbl_extend('force', {}, item)
    local number = shown_inds[i] or i

    copy.text = string.format(
      '%' .. width .. 'd │ %s',
      number,
      item.text or ''
    )

    numbered_items[i] = copy
  end

  MiniPick.default_show(
    buf_id,
    numbered_items,
    query,
    { show_icons = true }
  )
end

-- Numeric-only query selects hunk by its original list number.
-- All other queries use standard MiniPick fuzzy matching.
local function match_hunks_by_number(stritems, inds, query)
  local prompt = table.concat(query)

  if prompt:match('^%d+$') then
    local index = tonumber(prompt)

    if index and index >= 1 and index <= #stritems then
      return { index }
    end

    return {}
  end

  return MiniPick.default_match(stritems, inds, query)
end

function M.setup()
  assert(_G.MiniPick, 'mini.pick must be set up before git_staged_hunks')
  assert(_G.MiniExtra, 'mini.extra must be set up before git_staged_hunks')

  -- Override only the staged picker.
  MiniPick.registry.git_hunks = function(local_opts, opts)
    local_opts = local_opts or {}

    if local_opts.scope ~= 'staged' then
      return MiniExtra.pickers.git_hunks(local_opts, opts)
    end

    local root = vim.trim(
      git_output(vim.fn.getcwd(), {
        'rev-parse',
        '--show-toplevel',
      }) or vim.fn.getcwd()
    )

    local picker_opts = vim.tbl_deep_extend('force', opts or {}, {
      source = {
        show = show_numbered_hunks,
        match = match_hunks_by_number,

        choose = function(item)
          vim.schedule(function()
            open_staged_diff(root, item)
          end)
        end,
      },
    })

    return MiniExtra.pickers.git_hunks(local_opts, picker_opts)
  end
end

return M
