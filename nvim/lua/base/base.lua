vim.wo.number = true
vim.opt.encoding = "utf-8"
vim.scriptencoding = "utf-8"
vim.opt.scrolloff = 4
vim.opt.swapfile = false
vim.opt.clipboard = "unnamedplus"
vim.opt.mousescroll = "ver:1,hor:1"
vim.api.nvim_set_option_value("colorcolumn", "80", {})
vim.opt.cursorline = true
vim.opt.termguicolors = true
vim.opt.wrap = false
vim.opt.autocomplete = true
vim.opt.ignorecase = true
vim.opt.shiftwidth = 2
vim.opt.tabstop = 2
vim.opt.softtabstop = 2
vim.opt.signcolumn="yes:1"
vim.opt.termguicolors = true
vim.opt.showtabline = 0

-- RUSSIAN
local cmd = vim.cmd
cmd("set keymap=russian-jcukenwin")
cmd("set iminsert=0")
cmd("set imsearch=0")
cmd("highlight lCursor guifg=NONE guibg=Cyan")
vim.keymap.set("i", "ij", "<C-^>")

vim.g.mapleader = " "
vim.keymap.set("i", "kk", "<C-c>")
vim.keymap.set({ "v", "n" }, "J", "<C-d>")
vim.keymap.set({ "v", "n" }, "K", "<C-u>")
vim.keymap.set({ "v", "n" }, "H", "^")
vim.keymap.set({ "v", "n" }, "L", "$")
vim.keymap.set({ "v"}, "L", "$h")
vim.keymap.set("n", "<leader>w", ":w<CR>")
vim.keymap.set({ "v", "n" }, "<leader>q", ":only<CR>:enew<CR>")
vim.keymap.set("t", "<C-k><C-k>", "<C-\\><C-n>")
vim.keymap.set("n", "<leader>cc", ":cclose<CR>")
vim.keymap.set("n", "<leader>co", ":copen<CR>")
vim.api.nvim_set_keymap("i", "<C-space>", "<C-x><C-o>", { noremap = true, silent = true })


-- wildmenu
vim.opt.wildmenu = true
vim.opt.wim="noselect:lastused,longest"
vim.o.wop="pum,tagfile"
vim.o.wildignorecase = true
vim.o.wildignore = "**/node_modules/**"
vim.o.wildignore = "**/venv/**"
vim.keymap.set("n","<leader>b", ":b <Tab>")
vim.o.pumborder = "rounded"
vim.opt.winborder="rounded"
-- this makes remap tab in command line possible
vim.o.wildcharm=9

-- QUICKFIX
vim.api.nvim_create_autocmd("FileType", {
	pattern = "qf", -- тип файла 'qf' означает quickfix
	callback = function()
		-- Включаем перенос длинных строк
		vim.wo.wrap = true
		-- Опционально: переносить строки по словам, а не резать посреди буквы
		vim.wo.linebreak = true
	end,
})

vim.keymap.set("n", "<C-j>", "<cmd>cnext<CR>")
vim.keymap.set("n", "<C-k>", "<cmd>cprev<CR>")
vim.keymap.set("n", "<C-h>", "<cmd>cclose<CR>")

-- Built In Find
-- path for find all files recursively
vim.opt.path=".,**"
vim.keymap.set("n","<leader>F", ":find <Tab>")
vim.opt.path:append("**")
-- Настраиваем генерацию списка файлов через unix find при нажатии Tab
-- Игнорируем node_modules, .git, dist и build
if vim.fn.executable("find") == 1 then
	vim.opt.wildignore:append({ "*/node_modules/*", "*/.git/*", "*/dist/*", "*/build/*" })
end


vim.cmd [[set completeopt+=menuone,noselect,popup]]

-- Comments -------------------------------------------------------------------
local autocmd = vim.api.nvim_create_autocmd
local augroup = vim.api.nvim_create_augroup

autocmd("FileType", {
	pattern = "*",
	callback = function()
		-- Disable comment on new line
		vim.opt.formatoptions:remove({ "c", "r", "o" })
	end,
	group = augroup("General", { clear = true }),
	desc = "Disable New Line Comment",
})

-- statusline
-- vim.o.laststatus = 3
-- vim.o.statusline =
-- 	"%{fnamemodify(getcwd(-1, tabpagenr()), '')}" ..
-- 	"    %t" ..
-- 	"%=%c"



vim.api.nvim_create_autocmd('FileType', {
  pattern = { "*.lua",  "*.md" },
  callback = function() vim.treesitter.start() end,
})


local venv_bin = vim.fn.expand("~/.venvs/nvim-tools/bin")
if vim.fn.isdirectory(venv_bin) == 1 then
  vim.env.PATH = venv_bin .. ":" .. vim.env.PATH
end
