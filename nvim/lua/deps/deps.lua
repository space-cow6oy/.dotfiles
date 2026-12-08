-- MASON
vim.pack.add({"https://github.com/mason-org/mason.nvim"})
mason = require("mason")
mason.setup({
  ensure_installed = {
	"lus_ls",
	"stylua",
	"marksman",
  }
})

vim.pack.add({"https://github.com/mason-org/mason-lspconfig.nvim"})
mason_lsp = require("mason-lspconfig")
mason_lsp.setup({
        ensure_installed = {
          "lua_ls",
          "marksman",
        }
})


-- LSP
vim.pack.add{
  { src = 'https://github.com/neovim/nvim-lspconfig' },
}
vim.lsp.enable({
  "stylua",
  "lua_ls",
  "marksman",
	"turtle_lsp"
})
vim.filetype.add({
  extension = { ttl = "turtle", turtle = "turtle", nq = "nquads", jsonld = "jsonld" },
})
vim.lsp.config("turtle_lsp", {
  settings = { turtle = {
    reasoning = { rules = "default", diagnostics = true },
    query = { reasoning = "default" },
  } },
})
vim.lsp.config("turtle_lsp", {
  cmd = { "turtle-lsp" },
  filetypes = { "turtle", "trig", "ntriples", "nquads", "jsonld", "sparql" },
  root_markers = { "turtle-lsp.json", ".git", "prefixes.ttl" },
})
vim.lsp.enable("turtle_lsp")

-- "@prefix ex: <...>", "PREFIX ex: <...>" and "SubClassOf(ex:A ex:B)" look
-- like a Vim modeline (" ex:"), which raises E518 on open. Turn modelines
-- off for Turtle, TriG, SPARQL, .ofn, .owl, .rdf and .owx files.
vim.api.nvim_create_autocmd("BufReadPre", {
  pattern = { "*.ttl", "*.turtle", "*.trig", "*.rq", "*.sparql", "*.ofn", "*.owl", "*.rdf", "*.owx" },
  callback = function() vim.opt_local.modeline = false end,
})


vim.keymap.set({ "n" }, "gs", function()
  vim.lsp.buf.signature_help({ border = "rounded" })
end, { silent = true, noremap = true, desc = "toggle signature" })

vim.keymap.set("n", "<leader>h", function()
  vim.lsp.buf.hover({ border = "rounded" })
end, { noremap = true, silent = true })

vim.keymap.set("n", "gd", function()
  vim.lsp.buf.definition({ border = "rounded" })
end, { noremap = true, silent = true })

vim.keymap.set("n", "<leader>d", ":lua vim.diagnostic.open_float()<CR>", { desc = "Error float" })

vim.api.nvim_create_autocmd('LspAttach', {
	group = vim.api.nvim_create_augroup('my.lsp', {}),
	callback = function(args)
		local client = assert(vim.lsp.get_client_by_id(args.data.client_id))
		if client:supports_method('textDocument/completion') then
			-- Optional: trigger autocompletion on EVERY keypress. May be slow!
			local chars = {}; for i = 32, 126 do table.insert(chars, string.char(i)) end
			client.server_capabilities.completionProvider.triggerCharacters = chars
			vim.lsp.completion.enable(true, client.id, args.buf, { autotrigger = true })
		end
	end,
})
