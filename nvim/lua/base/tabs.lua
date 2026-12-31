local M = {}

local api = vim.api
local MiniPick = require("mini.pick")

local highlight_ns = api.nvim_create_namespace("ProjectTabs")

-- =========================================================
-- Highlights
-- =========================================================

local function set_highlights()
  api.nvim_set_hl(0, "ProjectTabCurrent", {
    link = "DiagnosticError",
  })

  api.nvim_set_hl(0, "ProjectTabName", {
    link = "DiagnosticWarn",
  })
end

-- =========================================================
-- Collect tabpages
-- =========================================================

local function get_tab_items()
  local items = {}
  local current_tab = api.nvim_get_current_tabpage()

  for number, tab in ipairs(api.nvim_list_tabpages()) do
    local cwd = vim.fn.getcwd(-1, number)

    -- Get custom project name.
    local ok, name = pcall(
      api.nvim_tabpage_get_var,
      tab,
      "project_name"
    )

    if not ok or type(name) ~= "string" or name == "" then
      name = vim.fn.fnamemodify(cwd, ":t")
    end

    -- Get current buffer in this tabpage.
    local win = api.nvim_tabpage_get_win(tab)
    local buf = api.nvim_win_get_buf(win)
    local file = api.nvim_buf_get_name(buf)

    if file == "" then
      file = "[No Name]"
    else
      file = vim.fn.fnamemodify(file, ":t")
    end

    local windows = api.nvim_tabpage_list_wins(tab)
    local is_current = tab == current_tab

    items[#items + 1] = {
      tab = tab,
      number = number,
      name = name,
      cwd = cwd,
      file = file,
      window_count = #windows,
      is_current = is_current,

      text = string.format(
        "%d  %s%s  |  %s  |  %s",
        number,
        name,
        is_current and " [current]" or "",
        cwd,
        file
      ),
    }
  end

  return items
end

-- =========================================================
-- Display
-- =========================================================

local function show_projects(buf_id, items, query)
  MiniPick.default_show(buf_id, items, query)

  api.nvim_buf_clear_namespace(
    buf_id,
    highlight_ns,
    0,
    -1
  )

  for i, item in ipairs(items) do
    -- Highlight project name.
    local name_start = #string.format(
      "%d  ",
      item.number
    )

    local name_end = name_start + #item.name

    api.nvim_buf_add_highlight(
      buf_id,
      highlight_ns,
      "ProjectTabName",
      i - 1,
      name_start,
      name_end
    )

    -- Highlight current marker.
    if item.is_current then
      local start_col, end_col =
        item.text:find("[current]", 1, true)

      if start_col then
        api.nvim_buf_add_highlight(
          buf_id,
          highlight_ns,
          "ProjectTabCurrent",
          i - 1,
          start_col - 1,
          end_col
        )
      end
    end
  end
end

-- =========================================================
-- Preview
-- =========================================================

local function preview(buf_id, item)
  local lines = {
    "Project: " .. item.name,
    "Tab: " .. item.number,
    "Directory: " .. item.cwd,
    "Windows: " .. item.window_count,
    "",
    "Open windows:",
  }

  for index, win in ipairs(
    api.nvim_tabpage_list_wins(item.tab)
  ) do
    local buf = api.nvim_win_get_buf(win)
    local path = api.nvim_buf_get_name(buf)

    if path == "" then
      path = "[No Name]"
    end

    local active =
      win == api.nvim_tabpage_get_win(item.tab)
      and "  [active]"
      or ""

    lines[#lines + 1] = string.format(
      "%d. %s%s",
      index,
      path,
      active
    )
  end

  api.nvim_buf_set_lines(
    buf_id,
    0,
    -1,
    false,
    lines
  )
end

-- =========================================================
-- Helpers
-- =========================================================

local function get_current_item()
  local matches = MiniPick.get_picker_matches()

  return matches and matches.current
end

-- =========================================================
-- Refresh picker
-- =========================================================

local function refresh_picker()
  if not MiniPick.is_picker_active() then
    return
  end

  MiniPick.set_picker_items(get_tab_items())
end

-- =========================================================
-- Move selected tabpage
--
-- direction:
--   -1 = left
--    1 = right
-- =========================================================

local function move_selected(direction)
  local item = get_current_item()

  if not item then
    return
  end

  if not api.nvim_tabpage_is_valid(item.tab) then
    return
  end

  local current_number =
    api.nvim_tabpage_get_number(item.tab)

  local total = #api.nvim_list_tabpages()

  local new_number = current_number + direction

  -- Check boundaries.
  if new_number < 1 or new_number > total then
    return
  end

  -- Get a window belonging to the selected tabpage.
  local win = api.nvim_tabpage_get_win(item.tab)

  -- Execute tabmove in the context of that tabpage.
  -- This allows us to move any tab without changing
  -- the picker's target window permanently.
  local ok, err = pcall(function()
    api.nvim_win_call(win, function()
      vim.cmd(
        direction < 0 and "tabmove -" or "tabmove +"
      )
    end)
  end)

  if not ok then
    vim.notify(
      "Could not move project: " .. tostring(err),
      vim.log.levels.ERROR
    )
    return
  end

  -- Refresh the picker items.
  refresh_picker()
end

-- =========================================================
-- Close selected tabpage
--
-- Closing is deferred until the picker has stopped.
-- This is important when closing the tabpage in which
-- the picker itself was opened.
-- =========================================================

local function close_tab(tab)
  if not api.nvim_tabpage_is_valid(tab) then
    return false, "Tabpage no longer exists"
  end

  local tabs = api.nvim_list_tabpages()

  -- Never close the last tabpage.
  if #tabs <= 1 then
    return false, "Cannot close the last tabpage"
  end

  -- Tabpage numbers can change, so resolve the current number
  -- from the stable tabpage ID.
  local number = api.nvim_tabpage_get_number(tab)

  -- Close by number. No bang: modified buffers are protected.
  local ok, err = pcall(function()
    vim.cmd(("%dtabclose"):format(number))
  end)

  if not ok then
    return false, err
  end

  return true
end

local function request_close_selected()
  local item = get_current_item()

  if not item then
    return nil
  end

  if #api.nvim_list_tabpages() <= 1 then
    vim.notify(
      "Cannot close the last tabpage",
      vim.log.levels.WARN
    )
    return nil
  end

  -- Custom mapping returning true stops mini.pick.
  -- The actual tabclose happens after MiniPick.start().
  return {
    tab = item.tab,
    query = MiniPick.get_picker_query(),
  }
end

-- =========================================================
-- Restore picker query after reopening
-- =========================================================

local function restore_query_on_next_start(query)
  if not query or #query == 0 then
    return
  end

  api.nvim_create_autocmd("User", {
    pattern = "MiniPickStart",
    once = true,

    callback = function()
      local opts = MiniPick.get_picker_opts()

      if opts
        and opts.source
        and opts.source.name == "Projects"
      then
        MiniPick.set_picker_query(query)
      end
    end,
  })
end

-- =========================================================
-- Project picker
-- =========================================================

function M.pick()
  while true do
    local pending_close = nil

    local selected = MiniPick.start({
      source = {
        name = "Projects",
        items = get_tab_items(),

        show = show_projects,

        choose = function()
          -- Let MiniPick return the selected item.
        end,

        preview = preview,
      },

      mappings = {
        -- Move project right.
        move_project_down = {
          char = "<C-j>",

          func = function()
            move_selected(1)
          end,
        },

        -- Move project left.
        move_project_up = {
          char = "<C-k>",

          func = function()
            move_selected(-1)
          end,
        },

        -- Delete selected project.
        delete_project = {
          char = "<C-d>",

          func = function()
            pending_close = request_close_selected()

            -- Stop picker only when an item was selected
            -- and a close operation was requested.
            return pending_close ~= nil
          end,
        },
      },
    })

    -- Handle deferred deletion.
    if pending_close then
      local ok, err = close_tab(pending_close.tab)

      if not ok then
        vim.notify(
          "Could not close project: " .. tostring(err),
          vim.log.levels.ERROR
        )
      end

      -- Reopen picker and preserve search query.
      restore_query_on_next_start(
        pending_close.query
      )

    else
      -- Normal selection: switch to selected project.
      if selected
        and api.nvim_tabpage_is_valid(selected.tab)
      then
        api.nvim_set_current_tabpage(selected.tab)
      end

      return
    end
  end
end

-- =========================================================
-- Rename current project
-- =========================================================

function M.rename()
  local tab = api.nvim_get_current_tabpage()
  local cwd = vim.fn.getcwd(-1, vim.fn.tabpagenr())

  local ok, old_name = pcall(
    api.nvim_tabpage_get_var,
    tab,
    "project_name"
  )

  if not ok or type(old_name) ~= "string" or old_name == "" then
    old_name = vim.fn.fnamemodify(cwd, ":t")
  end

  vim.ui.input({
    prompt = "Project name: ",
    default = old_name,
  }, function(name)
    if name == nil then
      return
    end

    if api.nvim_tabpage_is_valid(tab) then
      api.nvim_tabpage_set_var(
        tab,
        "project_name",
        name
      )
    end
  end)
end

-- =========================================================
-- Create new project
-- =========================================================

function M.new()
  vim.ui.input({
    prompt = "Project directory: ",
    default = vim.fn.getcwd(),
  }, function(path)
    if not path or path == "" then
      return
    end

    path = vim.fn.fnamemodify(
      vim.fn.expand(path),
      ":p"
    )

    if vim.fn.isdirectory(path) ~= 1 then
      vim.notify(
        "Directory does not exist: " .. path,
        vim.log.levels.ERROR
      )
      return
    end

    vim.cmd("tabnew")

    vim.cmd(
      "tcd " .. vim.fn.fnameescape(path)
    )

    local tab = api.nvim_get_current_tabpage()

    api.nvim_tabpage_set_var(
      tab,
      "project_name",
      vim.fn.fnamemodify(path, ":t")
    )
  end)
end

-- =========================================================
-- Move current project
-- =========================================================

function M.move_left()
  vim.cmd("tabmove -")
end

function M.move_right()
  vim.cmd("tabmove +")
end

-- =========================================================
-- Close current project
-- =========================================================

function M.close()
  vim.cmd("tabclose")
end

-- =========================================================
-- Setup
-- =========================================================

function M.setup()
  set_highlights()

  -- Reapply highlights after colorscheme changes.
  local group = api.nvim_create_augroup(
    "ProjectTabsHighlights",
    { clear = true }
  )

  api.nvim_create_autocmd("ColorScheme", {
    group = group,
    callback = set_highlights,
  })

  local map = vim.keymap.set

  map("n", "<leader>tt", M.pick, {
    desc = "Pick project",
  })

  map("n", "<leader>tr", M.rename, {
    desc = "Rename project",
  })

  map("n", "<leader>tn", M.new, {
    desc = "New project",
  })

  map("n", "<leader>t[", M.move_left, {
    desc = "Move project left",
  })

  map("n", "<leader>t]", M.move_right, {
    desc = "Move project right",
  })

  map("n", "<leader>tx", M.close, {
    desc = "Close project",
  })
end

return M
