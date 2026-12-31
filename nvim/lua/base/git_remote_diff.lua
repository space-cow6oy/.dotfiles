-- Compare the current branch's merge-base with its upstream.
-- Pick a changed file with mini.pick, then inspect both versions using
-- Neovim's native diff mode in a dedicated new tab.
-- Requires mini.pick and Neovim 0.10+ (vim.system).

local M = {}

local function notify_error(message)
  vim.notify(message, vim.log.levels.ERROR, { title = 'Git remote diff' })
end

local function run_git(cwd, args)
  local command = { 'git' }
  vim.list_extend(command, args)
  return vim.system(command, { cwd = cwd, text = true }):wait()
end

local function get_repo_root()
  local dirs = {}
  local seen = {}
  local uv = vim.uv or vim.loop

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

    -- Only pass real, existing directories to vim.system(). In particular,
    -- ignore scratch-buffer names such as "HEAD <hash> — file.md".
    if not stat or stat.type ~= 'directory' or seen[absolute] then
      return
    end

    seen[absolute] = true
    table.insert(dirs, absolute)
  end

  local current_buf = vim.api.nvim_get_current_buf()

  -- A Git diff scratch buffer is usually buftype=nofile and its buffer name
  -- is descriptive, not a filesystem path. Never treat it as a file path.
  if vim.bo[current_buf].buftype == '' then
    local current_file = vim.api.nvim_buf_get_name(current_buf)
    if current_file ~= '' then
      local absolute = vim.fn.fnamemodify(current_file, ':p')
      local stat = uv.fs_stat(absolute)

      if stat and stat.type == 'directory' then
        add_existing_dir(absolute)
      elseif stat and stat.type == 'file' then
        add_existing_dir(vim.fs.dirname(absolute))
      else
        -- Unsaved normal buffers are okay if their parent directory exists.
        add_existing_dir(vim.fs.dirname(absolute))
      end
    end
  end

  -- The current window/tab/global working directory is the safe fallback.
  add_existing_dir(vim.fn.getcwd())

  for _, dir in ipairs(dirs) do
    local ok, process = pcall(vim.system,
      { 'git', 'rev-parse', '--show-toplevel' },
      { cwd = dir, text = true }
    )

    if ok then
      local wait_ok, result = pcall(function()
        return process:wait()
      end)

      if wait_ok and result.code == 0 then
        return vim.trim(result.stdout)
      end
    end
  end

  return nil, 'Not inside a Git repository (current buffer may be a scratch buffer; check :pwd)'
end

local function read_blob(root, revision, path)
  local result = run_git(root, { 'show', revision .. ':' .. path })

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

local function to_lines(content)
  if content == '' then
    return {}
  end

  local lines = vim.split(content, '\n', { plain = true })
  if content:sub(-1) == '\n' then
    table.remove(lines)
  end
  return lines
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
  vim.api.nvim_buf_set_name(buf, unique_buffer_name(label .. ' — ' .. path))

  vim.bo[buf].buftype = 'nofile'
  vim.bo[buf].bufhidden = 'hide'
  vim.bo[buf].swapfile = false
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, to_lines(content))
  vim.bo[buf].modifiable = false
  vim.bo[buf].filetype = vim.filetype.match({ filename = path }) or ''

  return buf
end

function M.open()
  if not _G.MiniPick then
    return notify_error('mini.pick is not set up')
  end

  local root, err = get_repo_root()
  if not root then
    return notify_error(err)
  end

  -- Resolve the upstream ref to a commit and find the common ancestor.
  local upstream_result = run_git(root, {
    'rev-parse', '--verify', '@{upstream}^{commit}',
  })
  if upstream_result.code ~= 0 then
    return notify_error('Current branch has no configured upstream')
  end
  local upstream = vim.trim(upstream_result.stdout)

  local base_result = run_git(root, {
    'merge-base', 'HEAD', upstream,
  })
  if base_result.code ~= 0 then
    return notify_error(vim.trim(base_result.stderr or 'Could not find merge base'))
  end
  local base = vim.trim(base_result.stdout)

  -- List the upstream-side net changes since the common ancestor.
  local files_result = run_git(root, {
    'diff', '--name-only', '--no-renames', base, upstream,
  })
  if files_result.code ~= 0 then
    return notify_error(vim.trim(files_result.stderr or 'Could not list changed files'))
  end

  if vim.trim(files_result.stdout or '') == '' then
    return vim.notify('No upstream-side file changes since the common ancestor', vim.log.levels.INFO)
  end

  -- Use the built-in CLI picker; no custom picker UI or preview implementation.
  local path = MiniPick.builtin.cli(
    {
      command = {
        'git', 'diff', '--name-only', '--no-renames', base, upstream,
      },
      spawn_opts = { cwd = root },
    },
    {
      source = {
        name = 'Upstream changes since merge-base',
        cwd = root,
      },
    }
  )

  if not path then
    return
  end
  path = path:gsub('\r$', '')

  local base_content, base_err = read_blob(root, base, path)
  local upstream_content, upstream_err = read_blob(root, upstream, path)

  if base_err or upstream_err then
    return notify_error(base_err or upstream_err)
  end
  if base_content == nil and upstream_content == nil then
    return notify_error('Could not read file from either revision: ' .. path)
  end

  -- Empty content represents a file absent on that side (added/deleted file).
  base_content = base_content or ''
  upstream_content = upstream_content or ''

  -- Open the comparison in its own tab so project tabs stay untouched.
  vim.cmd('tabnew')
  local base_win = vim.api.nvim_get_current_win()
  local base_buf = make_scratch_buffer('merge-base ' .. base:sub(1, 8), path, base_content)
  vim.api.nvim_win_set_buf(base_win, base_buf)

  vim.cmd('belowright new')
  local upstream_win = vim.api.nvim_get_current_win()
  local upstream_buf = make_scratch_buffer('upstream ' .. upstream:sub(1, 8), path, upstream_content)
  vim.api.nvim_win_set_buf(upstream_win, upstream_buf)

  -- Enable diff only in these two windows (not every window in the tab).
  vim.api.nvim_win_call(base_win, function() vim.cmd('diffthis') end)
  vim.api.nvim_win_call(upstream_win, function() vim.cmd('diffthis') end)
  vim.api.nvim_set_current_win(upstream_win)
end

function M.setup()
  vim.api.nvim_create_user_command('GitRemoteDiff', M.open, {
    desc = 'Pick upstream-changed file and compare merge-base with upstream',
    force = true,
  })
end

return M
