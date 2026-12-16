vim.api.nvim_create_user_command("QfReplace", function()
    vim.cmd("botright 3new")

    local buf = vim.api.nvim_get_current_buf()

    vim.bo[buf].buftype = "nofile"
    vim.bo[buf].bufhidden = "wipe"
    vim.bo[buf].swapfile = false

    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "", "" })

    vim.notify("Line 1: old | Line 2: new | Enter: apply | q: cancel")
-- replaced with confirm
    vim.keymap.set("n", "<CR>", function()
        local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
        local old, new = lines[1], lines[2]

        if old == "" or new == "" then
            vim.notify("Both words are required", vim.log.levels.WARN)
            return
        end

        vim.cmd("close")

        old = vim.fn.escape(old, [[/\]])
        new = vim.fn.escape(new, [[&~/\|]])

        vim.cmd("cdo s/\\V" .. old .. "/" .. new .. "/g")
    end, { buffer = buf })

    vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = buf })
end, {})

vim.api.nvim_create_user_command("QfReplaceWithConfirm", function()
    vim.cmd("botright 3new")

    local buf = vim.api.nvim_get_current_buf()

    vim.bo[buf].buftype = "nofile"
    vim.bo[buf].bufhidden = "wipe"
    vim.bo[buf].swapfile = false

    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "", "" })

    vim.notify("Line 1: old | Line 2: new | Enter: apply | q: cancel")
-- replaced with confirm
    vim.keymap.set("n", "<CR>", function()
        local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
        local old, new = lines[1], lines[2]

        if old == "" or new == "" then
            vim.notify("Both words are required", vim.log.levels.WARN)
            return
        end

        vim.cmd("close")

        old = vim.fn.escape(old, [[/\]])
        new = vim.fn.escape(new, [[&~/\|]])

        vim.cmd("cdo s/\\V" .. old .. "/" .. new .. "/gc")
    end, { buffer = buf })

    vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = buf })
end, {})
