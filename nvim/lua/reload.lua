local function reload_workflow()

	for name in pairs(package.loaded) do
		if name == "workflow" or name:match("^workflow%.") then
			print(name .. "  reloaded")
			package.loaded[name] = nil
		end
	end

	local ok, error = pcall(function()
		require("workflow").setup()
	end)

	if ok then 
		print(ok)
		vim.cmd("cclose")
		vim.notify("module reloaded successfully", vim.log.levels.INFO)
		return
	end

	local str = error

	local file = str:match("^(.-):")	 
	local lnum = str:match(":(.-):")
	local err = str:match(":.-:(.*)")
	local buf = vim.api.nvim_buf_get_name(0)
	local items = {
		bufnr = vim.fn.fnamemodify(buf, ":t") ,
		filename = file ,
		lnum = lnum ,
		col = 1  , 
		type = "E" ,
		text = err ,
	}
	print(vim.inspect(items))

	vim.fn.setqflist({}, "r", {
		items = {
			items
		}
	})
	
	vim.cmd("copen")

end

reload_workflow()

vim.api.nvim_create_user_command(
	"WorkflowReload",
	reload_workflow,
	{ desc = "Reload my workflow", force = true }
)

