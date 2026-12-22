vim.keymap.set("n", "<leader>1", ":1argument<CR>")
vim.keymap.set("n", "<leader>2", ":2argument<CR>")
vim.keymap.set("n", "<leader>3", ":3argument<CR>")
vim.keymap.set("n", "<leader>4", ":4argument<CR>")
vim.keymap.set("n", "<leader>5", ":5argument<CR>")
vim.keymap.set("n", "<leader>5", ":6argument<CR>")
vim.keymap.set("n", "<leader>al", ":ArgNumbers<CR>")
vim.keymap.set("n", "<leader>aa", ":argadd %<CR>")

vim.api.nvim_create_autocmd("TabNewEntered", {
	callback = function()
		vim.cmd("arglocal")
		vim.cmd("%argdelete ")
	end
})

vim.api.nvim_create_user_command(
	"ArgNumbers",
	function()
		local args = vim.fn.argv()
		local current = vim.fn.argidx()

		if #args == 0 then
			print("Argument list is empty")
			return
		end

		local lines = {}

		for i, file in ipairs(args) do
			local marker = (i - 1 == current) and " <-- current" or ""

			table.insert(
				lines,
				string.format("%2d. %s%s", i, file, marker)
			)
		end

		print(table.concat(lines, "\n"))

	end,
	{
		desc = "Show numbered argument list"
	}
)

