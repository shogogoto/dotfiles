-- Run from the repository root:
-- nvim --headless -u NONE -i NONE -l config/nvim/tests/code_action.lua
-- Uses the already installed Snacks; never bootstraps or updates plugins.
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
local snacks_path = vim.fn.stdpath("data") .. "/lazy/snacks.nvim"
assert(vim.fn.isdirectory(snacks_path) == 1, "Install the configured Snacks before running this test")
vim.opt.rtp:prepend(snacks_path)
vim.o.columns = 120
vim.o.lines = 40

local spec
for _, plugin in ipairs(dofile(root .. "/lua/plugins/code_action.lua")) do
	if plugin[1] == "folke/snacks.nvim" then
		spec = plugin
	end
end
assert(spec and spec.lazy == false, "The select UI must be available without a prior picker command")
local native_select = vim.ui.select
local snacks = require("snacks")
snacks.setup(spec.opts)
vim.api.nvim_exec_autocmds("UIEnter", {})
assert(vim.ui.select ~= native_select, "Standard LSP code actions must use the floating selector")

local function wait_for(predicate, message)
	assert(vim.wait(3000, predicate, 10), message)
end

-- Neovim passes the action together with its LSP handler context.
local first = { ctx = { client_id = 0 }, action = { title = "用語の埋め込み補完" } }
local second = { ctx = { client_id = 0 }, action = { title = "関係を保って順番を反転: 帰納論理" } }
local calls = {}
local function choose(item, index)
	calls[#calls + 1] = { item = item, index = index }
end
local function open(items)
	return vim.ui.select(items, {
		kind = "codeaction",
		prompt = "Code actions:",
		format_item = function(item)
			return item.action.title
		end,
	}, choose)
end

local picker = open({ first, second })
wait_for(function()
	return picker.list:count() == 2 and picker.input.win:win_valid()
end, "The selector must show both actions")
assert(#calls == 0, "Opening the menu must not execute an action")
assert(vim.api.nvim_win_get_config(picker.input.win.win).relative ~= "", "Expected a floating window")
picker.input:set("反転")
picker:find()
wait_for(function()
	return picker.list:count() == 1 and picker.list:get(1).item == second
end, "Typing must filter Japanese action labels")
picker:action("confirm")
wait_for(function()
	return #calls == 1
end, "Confirm must invoke the selection callback")
assert(calls[1].item == second and calls[1].index == 2, "Keep the original action and index")

local cancelled = open({ first })
wait_for(function()
	return cancelled.input.win:win_valid()
end, "A single action must also open a menu")
assert(#calls == 1, "Do not auto-apply a single code action")
local escape = cancelled.opts.win.input.keys["<Esc>"]
assert(escape[1] == "cancel" and vim.tbl_contains(escape.mode, "i"), "Esc must cancel in insert mode")
cancelled:action("cancel")
wait_for(function()
	return #calls == 2
end, "Cancel must invoke the callback exactly once")
assert(calls[2].item == nil and calls[2].index == nil, "Cancel must not select an action")
vim.wait(50, function()
	return false
end)
assert(#calls == 2 and #snacks.picker.get() == 0, "Do not retain a picker or repeat its callback")
print("Code action floating selector tests passed")
vim.cmd("qa!")
