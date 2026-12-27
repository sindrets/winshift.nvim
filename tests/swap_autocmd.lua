vim.opt.runtimepath:prepend(vim.fn.getcwd())
local api = vim.api
local original = api.nvim_get_current_win()
local original_buf = api.nvim_get_current_buf()
vim.cmd("vsplit")
local target = api.nvim_get_current_win()
local terminal_buf = api.nvim_create_buf(true, false)
api.nvim_win_set_buf(target, terminal_buf)
vim.fn.termopen({ "/bin/cat" })
vim.cmd("stopinsert")
api.nvim_set_current_win(original)

local original_pos = api.nvim_win_get_position(original)
local target_pos = api.nvim_win_get_position(target)
local events = {}
api.nvim_create_autocmd({ "WinEnter", "BufWinEnter", "BufEnter" }, {
  pattern = "term://*",
  callback = function(ev)
    events[#events + 1] = ev.event
  end,
})

require("winshift").setup({
  window_picker = function()
    return target
  end,
  highlight_moving_win = false,
})
local lib = require("winshift.lib")
local before_ignore = vim.o.eventignore
lib.start_swap_mode()
assert(vim.deep_equal(events, {}), "unexpected terminal events: " .. vim.inspect(events))
assert(api.nvim_get_current_win() == original, "swap must keep the current window")
assert(api.nvim_win_get_buf(original) == original_buf, "original window's buffer changed")
assert(api.nvim_win_get_buf(target) == terminal_buf, "terminal window's buffer changed")
assert(
  vim.deep_equal(api.nvim_win_get_position(original), target_pos),
  "original window was not swapped"
)
assert(
  vim.deep_equal(api.nvim_win_get_position(target), original_pos),
  "target window was not swapped"
)
assert(vim.o.eventignore == before_ignore, "eventignore was not restored")

-- A failed swap must restore existing ignored events and report the failure.
vim.o.eventignore = "BufLeave"
local original_swap = lib.swap_leaves
local utils = require("winshift.utils")
local original_echo = utils._echo_multiline
local reported
lib.swap_leaves = function()
  error("test swap failure")
end
utils._echo_multiline = function(message)
  reported = message
end
lib.start_swap_mode()
lib.swap_leaves = original_swap
utils._echo_multiline = original_echo
assert(vim.o.eventignore == "BufLeave", "eventignore was not restored after error")
assert(reported and reported:find("test swap failure", 1, true), "swap error was not reported")
vim.cmd("qa!")
