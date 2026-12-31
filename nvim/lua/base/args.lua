local M = {}

local api = vim.api
local MiniPick = require("mini.pick")

local highlight_ns = api.nvim_create_namespace("ArgListPicker")
local session_loading = false

-- =========================================================
-- Highlights
-- =========================================================

local function set_highlights()
  api.nvim_set_hl(0, "ArgListCurrent", {
    link = "DiagnosticInfo",
  })
end

-- =========================================================
-- Per-tab argument lists
-- =========================================================

-- Create an independent argument list for a new tab.
local function init_new_tab_arglist()
  -- Do not overwrite argument lists restored from a session.
  if session_loading or vim.g.SessionLoad == 1 then
    return
  end

  -- Create a local copy of the global argument list.
  vim.cmd("arglocal")

  -- New tabs start with an empty argument list.
  if vim.fn.argc() > 0 then
    vim.cmd("%argdelete")
  end
end

-- =========================================================
-- Helpers
-- =========================================================

local function normalize_path(path, cwd)
  path = vim.fn.expand(path)

  -- Resolve relative paths against the target window's cwd.
  if not path:match("^/") and not path:match("^%a:[/\\]") then
    path = vim.fs.joinpath(cwd, path)
  end

  return vim.fs.normalize(path)
end

local function get_target_window()
  local state = MiniPick.get_picker_state()

  if not state then
    return nil
  end

  local target = state.windows.target

  if not api.nvim_win_is_valid(target) then
    return nil
  end

  return target
end

-- =========================================================
-- Collect argument list
-- =========================================================

local function get_items(win)
  if not api.nvim_win_is_valid(win) then
    return {}
  end

  return api.nvim_win_call(win, function()
    local args = vim.fn.argv()
    local current = vim.fn.argidx()
    local cwd = vim.fn.getcwd()

    local items = {}

    for index, path in ipairs(args) do
      local full_path = normalize_path(path, cwd)

      local display_path = vim.fn.fnamemodify(
        full_path,
        ":~:."
      )

      local is_current = (index - 1) == current

      items[#items + 1] = {
        index = index,
        path = path,
        full_path = full_path,
        cwd = cwd,
        is_current = is_current,

        text = string.format(
          "%2d. %s%s",
          index,
          display_path,
          is_current and " [current]" or ""
        ),
      }
    end

    return items
  end)
end

-- =========================================================
-- Picker rendering
-- =========================================================

local function show_items(buf_id, items, query)
  MiniPick.default_show(buf_id, items, query)

  api.nvim_buf_clear_namespace(
    buf_id,
    highlight_ns,
    0,
    -1
  )

  for i, item in ipairs(items) do
    if item.is_current then
      local start_col, end_col =
        item.text:find("[current]", 1, true)

      if start_col then
        api.nvim_buf_add_highlight(
          buf_id,
          highlight_ns,
          "ArgListCurrent",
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

local function get_preview_content(path, cwd)
  local normalized = normalize_path(path, cwd)

  -- Prefer an already loaded buffer to show unsaved changes.
  for _, buf in ipairs(api.nvim_list_bufs()) do
    if api.nvim_buf_is_loaded(buf) then
      local name = api.nvim_buf_get_name(buf)

      if name ~= "" then
        if normalize_path(name, cwd) == normalized then
          return api.nvim_buf_get_lines(
            buf,
            0,
            200,
            false
          )
        end
      end
    end
  end

  -- Otherwise read file from disk.
  if vim.fn.filereadable(normalized) == 1 then
    return vim.fn.readfile(normalized, "", 200)
  end

  return { "[File does not exist]" }
end

local function preview(buf_id, item)
  local lines = {
    "Argument: " .. item.index,
    "Path: " .. item.full_path,
    item.is_current and "Current argument" or "",
    "",
  }

  vim.list_extend(
    lines,
    get_preview_content(item.full_path, item.cwd)
  )

  api.nvim_buf_set_lines(
    buf_id,
    0,
    -1,
    false,
    lines
  )
end

-- =========================================================
-- Choose
-- =========================================================

local function choose(item)
  local target = get_target_window()

  if not target then
    return
  end

  api.nvim_win_call(target, function()
    vim.cmd(("%dargument"):format(item.index))
  end)
end

-- =========================================================
-- Refresh
-- =========================================================

local function refresh_picker(target)
  if not api.nvim_win_is_valid(target) then
    return
  end

  MiniPick.set_picker_items(get_items(target))
end

-- =========================================================
-- Remove selected argument
-- =========================================================

local function remove_selected()
  local matches = MiniPick.get_picker_matches()
  local item = matches and matches.current

  if not item then
    return
  end

  local target = get_target_window()

  if not target then
    return
  end

  local ok, err = pcall(function()
    api.nvim_win_call(target, function()
      vim.cmd(("%dargdelete"):format(item.index))
    end)
  end)

  if not ok then
    vim.notify(
      "Could not remove argument: " .. tostring(err),
      vim.log.levels.ERROR
    )
    return
  end

  vim.notify(
    "Removed: " .. item.path,
    vim.log.levels.INFO
  )

  refresh_picker(target)
end

-- =========================================================
-- Move selected argument
-- direction:
--   -1 = up
--    1 = down
-- =========================================================

local function move_selected(direction)
  local matches = MiniPick.get_picker_matches()
  local item = matches and matches.current

  if not item then
    return
  end

  local target = get_target_window()

  if not target then
    return
  end

  local ok, moved = pcall(function()
    return api.nvim_win_call(target, function()
      local args = vim.fn.argv()

      local from = item.index
      local to = from + direction

      -- Check boundaries.
      if from < 1 or to < 1 or to > #args then
        return false
      end

      local path = args[from]

      -- Remember current argument index.
      -- argidx() is zero-based. -1 means no current argument.
      local current = vim.fn.argidx() + 1

      -- Calculate the final position of current argument.
      local new_current = current

      if current == from then
        new_current = to
      elseif current == to then
        new_current = from
      end

      -- Remove selected argument.
      vim.cmd(("%dargdelete"):format(from))

      -- Insert at the new position.
      -- argadd count means "insert after this index".
      -- 0argadd inserts before the first argument.
      local insert_after

      if direction == 1 then
        insert_after = from
      else
        insert_after = from - 2
      end

      vim.cmd(
        ("%dargadd %s"):format(
          insert_after,
          vim.fn.fnameescape(path)
        )
      )

      -- Restore the previously active argument.
      if new_current > 0 and new_current <= vim.fn.argc() then
        vim.cmd(
          ("%dargument"):format(new_current)
        )
      end

      return true
    end)
  end)

  if not ok then
    vim.notify(
      "Could not move argument: " .. tostring(moved),
      vim.log.levels.ERROR
    )
    return
  end

  if not moved then
    vim.notify(
      direction == 1
        and "Already at the bottom"
        or "Already at the top",
      vim.log.levels.INFO
    )
    return
  end

  -- Update picker without closing it.
  refresh_picker(target)
end

-- =========================================================
-- Main picker
-- =========================================================

function M.pick()
  local target = api.nvim_get_current_win()
  local items = get_items(target)

  if #items == 0 then
    vim.notify(
      "Argument list is empty",
      vim.log.levels.INFO
    )
    return
  end

  local cwd = api.nvim_win_call(target, function()
    return vim.fn.getcwd()
  end)

  MiniPick.start({
    source = {
      name = "Argument List",
      cwd = cwd,
      items = items,

      show = show_items,
      preview = preview,
      choose = choose,
    },

    mappings = {
      move_entry_down = {
        char = "<C-j>",
        func = function()
          move_selected(1)
        end,
      },

      move_entry_up = {
        char = "<C-k>",
        func = function()
          move_selected(-1)
        end,
      },

      remove_entry = {
        char = "<C-d>",
        func = remove_selected,
      },
    },
  })
end

-- =========================================================
-- Add current file
-- =========================================================

function M.add_current()
  local target = api.nvim_get_current_win()

  local ok, err = pcall(function()
    api.nvim_win_call(target, function()
      local path = api.nvim_buf_get_name(0)

      if path == "" then
        vim.notify(
          "Current buffer has no filename",
          vim.log.levels.WARN
        )
        return
      end

      local cwd = vim.fn.getcwd()
      local full_path = normalize_path(path, cwd)

      -- Avoid duplicates.
      for _, arg in ipairs(vim.fn.argv()) do
        if normalize_path(arg, cwd) == full_path then
          vim.notify(
            "Already in argument list: "
              .. vim.fn.fnamemodify(path, ":t"),
            vim.log.levels.INFO
          )
          return
        end
      end

      vim.cmd(
        "argadd " .. vim.fn.fnameescape(path)
      )

      vim.notify(
        "Added: " .. vim.fn.fnamemodify(path, ":t"),
        vim.log.levels.INFO
      )
    end)
  end)

  if not ok then
    vim.notify(
      "Could not add argument: " .. tostring(err),
      vim.log.levels.ERROR
    )
  end
end

-- =========================================================
-- Remove current argument
-- =========================================================

function M.remove_current()
  local target = api.nvim_get_current_win()

  api.nvim_win_call(target, function()
    local current = vim.fn.argidx()

    if current < 0 then
      vim.notify(
        "Current file is not in argument list",
        vim.log.levels.INFO
      )
      return
    end

    vim.cmd(
      ("%dargdelete"):format(current + 1)
    )
  end)
end

-- =========================================================
-- Jump to argument by number
-- =========================================================

function M.goto_arg(index)
  local target = api.nvim_get_current_win()

  api.nvim_win_call(target, function()
    local count = vim.fn.argc()

    if index < 1 or index > count then
      vim.notify(
        "Argument " .. index .. " does not exist",
        vim.log.levels.WARN
      )
      return
    end

    vim.cmd(
      ("%dargument"):format(index)
    )
  end)
end

-- =========================================================
-- Setup
-- =========================================================

function M.setup()
  set_highlights()

  -- Convert initial global argument list into a local one.
  -- Existing startup arguments are preserved.
  if vim.fn.arglistid() == 0 then
    vim.cmd("arglocal")
  end

  local group = api.nvim_create_augroup(
    "ArgListManager",
    { clear = true }
  )

  -- Protect argument lists restored by :mksession.
  api.nvim_create_autocmd("SessionLoadPre", {
    group = group,
    callback = function()
      session_loading = true
    end,
  })

  api.nvim_create_autocmd("SessionLoadPost", {
    group = group,
    callback = function()
      session_loading = false
    end,
  })

  -- Every newly created tab gets its own empty local list.
  api.nvim_create_autocmd("TabNewEntered", {
    group = group,
    callback = init_new_tab_arglist,
  })

  -- Reapply highlights after colorscheme changes.
  api.nvim_create_autocmd("ColorScheme", {
    group = group,
    callback = set_highlights,
  })

  local map = vim.keymap.set

  map("n", "<leader>al", M.pick, {
    desc = "Pick argument",
  })

  map("n", "<leader>aa", M.add_current, {
    desc = "Add current file to argument list",
  })

  map("n", "<leader>ar", M.remove_current, {
    desc = "Remove current argument",
  })

  -- Direct navigation by argument number.
  for i = 1, 6 do
    map("n", "<leader>" .. i, function()
      M.goto_arg(i)
    end, {
      desc = "Go to argument " .. i,
    })
  end

  -- Commands.
  pcall(api.nvim_del_user_command, "ArgPick")
  pcall(api.nvim_del_user_command, "ArgNumbers")

  api.nvim_create_user_command(
    "ArgPick",
    M.pick,
    { desc = "Pick from argument list" }
  )

  api.nvim_create_user_command(
    "ArgNumbers",
    M.pick,
    { desc = "Open argument list picker" }
  )
end

return M
