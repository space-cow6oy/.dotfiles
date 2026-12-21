vim.opt.shiftwidth = 2
vim.opt.tabstop = 2
vim.opt.softtabstop = 2

-- use treesitter over syntax
vim.treesitter.start()

vim.bo.includeexpr = [[v:lua.require'vim._ftplugin.lua'.includeexpr(v:fname)]]
vim.bo.omnifunc = 'v:lua.vim.lua_omnifunc'
vim.wo[0][0].foldexpr = 'v:lua.vim.treesitter.foldexpr()'

vim.b.undo_ftplugin = (vim.b.undo_ftplugin or '')
  .. '\n call v:lua.vim.treesitter.stop()'
  .. '\n setl omnifunc< foldexpr< includeexpr<'

vim.bo.filetype = 'lua'
vim.bo.syntax = 'lua'



local function source_to_qf()

	local file = vim.api.nvim_buf_get_name(0)

	if file == "" then
			return
	end

	vim.g._source_qf_error = nil

	local script = ([[
		try
				execute 'source' fnameescape(%s)
		catch
				let g:_source_qf_error = {
						\ 'exception': v:exception,
						\ 'throwpoint': v:throwpoint
						\ }
		endtry
	]]):format(vim.fn.string(file))

	local ok, err = pcall(vim.api.nvim_exec2, script, { output = false })

	local e = vim.g._source_qf_error
	vim.g._source_qf_error = nil

	if not ok and not e then
			e = {
					exception = tostring(err),
					throwpoint = "",
			}
	end

	local items = {}

	if e then
			local escaped = file:gsub("([^%w])", "%%%1")

			-- Lua errors often contain file.lua:line:
			-- Vimscript errors contain script filename[line] in throwpoint.
			local lnum = tonumber(
					tostring(e.exception):match(escaped .. ":(%d+):")
					or tostring(e.throwpoint):match(
							"script " .. escaped .. "%[(%d+)%]"
					)
			) or 1

			items[1] = {
				filename = file,
				lnum = lnum,
				col = 1,
				type = "E",
				text = tostring(e.exception) .. " " .. tostring(e.throwpoint),
			}
	end

	vim.fn.setqflist({}, "r", {
		title = "source " .. vim.fn.fnamemodify(file, ":t"),
		items = items,
	})

	if #items > 0 then
			vim.cmd("copen")
			vim.cmd("cc")
	else
			vim.notify("Source OK")
	end
end

vim.api.nvim_create_user_command("SourceQF", source_to_qf, {})

local api = vim.api
local opts = {
  noremap = true,
  silent = false
}

-- Установка мапинга
api.nvim_buf_set_keymap(
  0,
  'n',
  '<leader>e',
  ':SourceQF<CR>',
  -- ':compiler python<CR>:silent! make | redraw!<CR>',
  opts
)
