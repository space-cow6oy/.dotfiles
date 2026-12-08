local M = {}

local ns = vim.api.nvim_create_namespace("mdtask_progress")
local scheduled = {}

-- Собираем все checkbox-задачи через Tree-sitter
local function collect_tasks(buf)
    local parser = vim.treesitter.get_parser(buf, "markdown")
    local trees = parser:parse()
    local tasks = {}

    local function walk(node)
        local kind = node:type()

        if kind == "task_list_marker_checked"
            or kind == "task_list_marker_unchecked" then

            local row = node:range()
            local line = vim.api.nvim_buf_get_lines(
                buf, row, row + 1, false
            )[1] or ""

            local leading = line:match("^[ \t]*") or ""

            table.insert(tasks, {
                row = row,
                indent = vim.fn.strdisplaywidth(leading),
                checked = kind == "task_list_marker_checked",
                children = {},
            })
        end

        for i = 0, node:child_count() - 1 do
            walk(node:child(i))
        end
    end

    for _, tree in ipairs(trees) do
        walk(tree:root())
    end

    table.sort(tasks, function(a, b)
        return a.row < b.row
    end)

    return tasks
end

-- Строим дерево по отступам
local function build_tree(tasks)
    local stack = {}

    for _, task in ipairs(tasks) do
        while #stack > 0
            and stack[#stack].indent >= task.indent do
            table.remove(stack)
        end

        local parent = stack[#stack]

        if parent then
            table.insert(parent.children, task)
        end

        table.insert(stack, task)
    end
end

-- Считаем прогресс по конечным подзадачам
local function get_progress(task)
    if #task.children == 0 then
        return task.checked and 1 or 0, 1
    end

    local done = 0
    local total = 0

    for _, child in ipairs(task.children) do
        local d, t = get_progress(child)
        done = done + d
        total = total + t
    end

    return done, total
end

-- Отображаем прогресс
local function render(buf, tasks)
    vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)

    for _, task in ipairs(tasks) do
        if #task.children > 0 then
            local done, total = get_progress(task)

            vim.api.nvim_buf_set_extmark(
                buf,
                ns,
                task.row,
                0,
                {
                    virt_text = {
                        {
                            string.format(" %d/%d", done, total),
                            "Comment",
                        },
                    },
                    virt_text_pos = "eol",
                }
            )
        end
    end
end

-- Полное обновление
local function refresh(buf)
    if not vim.api.nvim_buf_is_valid(buf) then
        return
    end

    if vim.bo[buf].filetype ~= "markdown" then
        return
    end

    local ok, tasks = pcall(collect_tasks, buf)

    if not ok then
        return
    end

    build_tree(tasks)
    render(buf, tasks)
end

-- Откладываем повторные обновления до следующего цикла
local function schedule_refresh(buf)
    if scheduled[buf] then
        return
    end

    scheduled[buf] = true

    vim.schedule(function()
        scheduled[buf] = nil
        refresh(buf)
    end)
end

function M.setup()
    local group = vim.api.nvim_create_augroup(
        "mdtask_progress",
        { clear = true }
    )

    vim.api.nvim_create_autocmd({
        "FileType",
        "BufEnter",
        "TextChanged",
        "TextChangedI",
    }, {
        group = group,
        callback = function(ev)
            if vim.bo[ev.buf].filetype == "markdown" then
                schedule_refresh(ev.buf)
            end
        end,
    })
end

return M
