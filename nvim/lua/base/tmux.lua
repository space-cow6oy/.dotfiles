vim.keymap.set("n", "<leader>t1", ":tabfirst<CR>")
vim.keymap.set("n", "<leader>t2", ":tabfirst<CR>:tabnext<CR>")
vim.keymap.set("n", "<leader>t3", ":tabfirst<CR>:tabnext<CR>:tabnext<CR>")
vim.keymap.set(
	"n",
	"<leader>t4",
	":tabfirst<CR>:tabnext<CR>:tabnext<CR>:tabnext<CR>"
)
vim.keymap.set("n", "<leader>tt", ":tabs<CR>")

local skip_session = vim.env.NVIM_NO_SESSION == "1"

vim.fn.mkdir(vim.fn.stdpath("state"), "p")
local session_file = vim.fn.stdpath("state") .. "/workspace.vim"

vim.opt.sessionoptions = {
	"blank",
	"buffers",
	"curdir",
	"folds",
	"help",
	"tabpages",
	"winsize",
	"terminal",
	"options"
}

vim.api.nvim_create_autocmd("VimLeavePre", {
	callback = function()
		if skip_session then
			return
		end

		vim.cmd("mksession! " .. vim.fn.fnameescape(session_file))
	end,
})

vim.api.nvim_create_autocmd("VimEnter", {
	once = true,
	callback = function()
		if not skip_session
			and vim.fn.argc() == 0
			and vim.v.this_session == ""
			and vim.fn.filereadable(session_file) == 1
		then
			vim.cmd("source " .. vim.fn.fnameescape(session_file))
		end
	end
})

vim.api.nvim_create_user_command("TabName",
	function(opts)
		vim.t.project_name = opts.args
		vim.cmd("redrawstatus")
	end,
	{
		nargs = 1,
	}
)

