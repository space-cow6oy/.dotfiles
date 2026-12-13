-- ============================================
-- Agentic (GigaCode) session management + inline diff tracking.
-- Sessions:  <C-\> restore last · <leader>al list · <leader>an new
-- Files:     <leader>as files · <leader>aa accept · <leader>ar reject
-- ============================================
local agentic = require("agentic")
local SessionRestore = require("agentic.session_restore")
local AgentInstance = require("agentic.acp.agent_instance")

agentic.setup({
	provider = "gigacode",
	acp_providers = {
		["gigacode"] = {
			name = "gigacode",
			command = "/opt/gigacode/bin/gigacode",
			args = { "--acp" },
		},
	},

	diff_preview = {
		enabled = true,
		layout = "split", -- inline (зелёная подсветка в файле), не side-by-side
		center_on_navigate_hunks = true,
	},

	folding = {
    tool_calls = {
      enabled = true,
      threshold = 0,
      fold_on_error = true,
    },
  },
  windows = {
	  position = 'bottom',
	  height = "30%"
  }

})









-- ============================================
-- Бинды  (только n, v — без insert mode!)
-- ============================================

--- Восстановить последнюю сессию
local function _restore_last_session()
	local agent = AgentInstance.get_instance("gigacode")
	if not agent then
		agentic.restore_session()
		return
	end

	agent:when_ready(function()
		agent:list_sessions(vim.fn.getcwd(), function(result, err)
			if err or not result or #result.sessions == 0 then
				vim.schedule(function() agentic.restore_session() end)
				return
			end
			local last_id = result.sessions[1].sessionId
			vim.schedule(function() SessionRestore.restore_by_id(last_id) end)
		end)
	end, function(err)
		vim.schedule(function()
			agentic.restore_session()
			vim.notify("Provider not ready: " .. (err.message or "unknown"), vim.log.levels.WARN)
		end)
	end)
end

-- Кнопки агента
vim.keymap.set({ "n", "v" }, "<C-\\>", _restore_last_session, {
	desc = "Restore last Agentic session",
})

vim.keymap.set({ "n", "v" }, "<leader>al", function()
	agentic.restore_session()
end, {
	desc = "List Agentic sessions",
})

vim.keymap.set({ "n", "v" }, "<leader>an", function()
	agentic.new_session()
end, {
	desc = "New Agentic session",
})

