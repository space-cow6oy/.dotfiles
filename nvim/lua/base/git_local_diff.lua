-- Compare the current branch's merge-base with HEAD.
-- Pick a locally changed file and inspect both versions using Neovim's native diff.
-- Opens a dedicated tab so existing project windows/tabs are not reused or modified.
-- Requires mini.pick and Neovim 0.10+ (vim.system).

local M = {}

local function notify_error(message)
  vim.notify(message, vim.log.levels.ERROR, { title = 'Git local diff' })
end

local function run_git(cwd, args, opts)
  local command = { 'git' }
  vim.list_extend(command, args)
  opts = opts or {}
  opts.cwd = cwd
  return vim.system(command, opts):wait()
end

local function get_repo_root()
  local uv = vim.uv or vim.loop
  local dirs, seen = {}, {}

  local function add_existing_dir(path)
    if type(path) ~= 'string' or path == '' then
      return
    end

    local absolute = vim.fn.fnamemodify(path, ':p')
    local stat = uv.fs_stat(absolute)

    if stat and stat.type == 'file' then
      absolute = vim.fs.dirname(absolute)
      stat = uv.fs_stat(absolute)
    end

    if not stat or stat.type ~= 'directory' or seen[absolute] then
      return
    end

    seen[absolute] = true
    dirs[#dirs + 1] = absolute
  end

  -- Prefer the directory of a real, ordinary file buffer.
  -- Ignore nofile/scratch buffers: their names are labels, not paths.
  local buf = vim.api.nvim_get_current_buf()
  if vim.bo[buf].buftype == '' then
    local name = vim.api.nvim_buf_get_name(buf)
    if name ~= '' then
      local absolute = vim.fn.fnamemodify(name, ':p')
      local stat = uv.fs_stat(absolute)
      if stat and stat.type == 'directory' then
        add_existing_dir(absolute)
      elseif stat and stat.type == 'file' then
        add_existing_dir(vim.fs.dirname(absolute))
      else
        add_existing_dir(vim.fs.dirname(absolute))
      end
    end
  end

  -- Fallback to the effective window/tab/global working directory.
  add_existing_dir(vim.fn.getcwd())

  for _, dir in ipairs(dirs) do
    local ok, process = pcall(vim.system, {
      'git', 'rev-parse', '--show-toplevel',
    }, { cwd = dir, text = true })

    if ok then
      local wait_ok, result = pcall(function()
        return process:wait()
      end)
      if wait_ok and result.code == 0 then
        return vim.trim(result.stdout)
      end
    end
  end

  return nil, 'Not inside a Git repository (check the current file or :pwd)'
end

-- Read the exact blob bytes. Do not use text=true here: it can strip the
-- trailing newline, which would make the Neovim diff differ from Git's diff.
local function read_blob(root, revision, path)
  local result = run_git(root, {
    'cat-file', 'blob', revision .. ':' .. path,
  })

  if result.code ~= 0 then
    -- A missing path on one side is expected for added/deleted files.
    return nil
  end

  local content = result.stdout or ''
  if content:find('\0', 1, true) then
    return nil, 'Binary files cannot be opened in a text diff: ' .. path
  end

  return content
end

local function content_to_lines(content)
  local fileformat = content:find('\r\n', 1, true) and 'dos' or 'unix'
  local normalized = content:gsub('\r\n', '\n')
  local has_eol = normalized:sub(-1) == '\n'
  local lines

  if normalized == '' then
    lines = { '' }
  else
    lines = vim.split(normalized, '\n', { plain = true })
    if has_eol then
      table.remove(lines)
    end
    if #lines == 0 then
      lines = { '' }
    end
  end

  return lines, fileformat, has_eol
end

local function unique_buffer_name(name)
  local candidate, suffix = name, 1
  while vim.fn.bufnr(candidate) ~= -1 do
    suffix = suffix + 1
    candidate = string.format('%s (%d)', name, suffix)
  end
  return candidate
end

local function make_scratch_buffer(label, path, content)
  local buf = vim.api.nvim_create_buf(false, true)
  local lines, fileformat, has_eol = content_to_lines(content)

  vim.api.nvim_buf_set_name(buf, unique_buffer_name(label .. ' — ' .. path))
  vim.bo[buf].buftype = 'nofile'
  vim.bo[buf].bufhidden = 'hide'
  vim.bo[buf].swapfile = false
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].filetype = vim.filetype.match({ filename = path }) or ''
  vim.bo[buf].fileformat = fileformat
  vim.bo[buf].endofline = has_eol
  vim.bo[buf].fixendofline = false
  vim.bo[buf].modifiable = false

  return buf
end

local function open_diff_tab(path, base, head, base_content, head_content)
  -- Open a clean, dedicated tab. Never replace the user's current project buffer
  -- or reuse windows from an existing diff/session.
  vim.cmd('tabnew')

  local base_win = vim.api.nvim_get_current_win()
  vim.api.nvim_win_call(base_win, function()
    vim.cmd('diffoff')
  end)
  vim.wo[base_win].winfixheight = false
  vim.wo[base_win].winfixwidth = false

  local base_buf = make_scratch_buffer(
    'merge-base ' .. base:sub(1, 8), path, base_content
  )
  vim.api.nvim_win_set_buf(base_win, base_buf)

  vim.cmd('belowright new')
  local head_win = vim.api.nvim_get_current_win()
  vim.api.nvim_win_call(head_win, function()
    vim.cmd('diffoff')
  end)
  vim.wo[head_win].winfixheight = false
  vim.wo[head_win].winfixwidth = false

  local head_buf = make_scratch_buffer(
    'HEAD ' .. head:sub(1, 8), path, head_content
  )
  vim.api.nvim_win_set_buf(head_win, head_buf)

  -- Enable native diff only in these two new windows.
  vim.api.nvim_win_call(base_win, function()
    vim.cmd('diffthis')
  end)
  vim.api.nvim_win_call(head_win, function()
    vim.cmd('diffthis')
  end)

  -- Give both horizontal diff windows equal height.
  vim.api.nvim_win_call(head_win, function()
    vim.cmd('wincmd =')
  end)

  vim.api.nvim_set_current_win(head_win)
end

function M.open()
  if not _G.MiniPick then
    return notify_error('mini.pick is not set up')
  end

  local root, err = get_repo_root()
  if not root then
    return notify_error(err)
  end

  local upstream_result = run_git(root, {
    'rev-parse', '--verify', '@{upstream}^{commit}',
  }, { text = true })
  if upstream_result.code ~= 0 then
    return notify_error('Current branch has no configured upstream')
  end
  local upstream = vim.trim(upstream_result.stdout)

  local head_result = run_git(root, {
    'rev-parse', '--verify', 'HEAD^{commit}',
  }, { text = true })
  if head_result.code ~= 0 then
    return notify_error(vim.trim(head_result.stderr or 'Could not resolve HEAD'))
  end
  local head = vim.trim(head_result.stdout)

  local base_result = run_git(root, {
    'merge-base', upstream, head,
  }, { text = true })
  if base_result.code ~= 0 then
    return notify_error(vim.trim(base_result.stderr or 'Could not find merge base'))
  end
  local base = vim.trim(base_result.stdout)

  local diff_args = {
    'diff', '--name-only', '--no-renames', base, head,
  }

  local files_result = run_git(root, diff_args, { text = true })
  if files_result.code ~= 0 then
    return notify_error(vim.trim(files_result.stderr or 'Could not list changed files'))
  end

  if vim.trim(files_result.stdout or '') == '' then
    return vim.notify(
      'No local file changes since the common ancestor',
      vim.log.levels.INFO
    )
  end

  local path = MiniPick.builtin.cli(
    {
      command = {
        'git', 'diff', '--name-only', '--no-renames', base, head,
      },
      spawn_opts = { cwd = root },
    },
    {
      source = {
        name = 'Local changes since merge-base',
        cwd = root,
      },
    }
  )

  if not path then
    return
  end
  path = path:gsub('\r$', '')

  local base_content, base_err = read_blob(root, base, path)
  local head_content, head_err = read_blob(root, head, path)

  if base_err or head_err then
    return notify_error(base_err or head_err)
  end
  if base_content == nil and head_content == nil then
    return notify_error('Could not read file from either revision: ' .. path)
  end

  -- Empty content represents a file absent on that side (added/deleted file).
  base_content = base_content or ''
  head_content = head_content or ''

  open_diff_tab(path, base, head, base_content, head_content)
end

function M.setup()
  vim.api.nvim_create_user_command('GitLocalDiff', M.open, {
    desc = 'Pick local changed file and compare merge-base with HEAD',
    force = true,
  })
end

return M
