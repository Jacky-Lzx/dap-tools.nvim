vim.opt.rtp:prepend(vim.fn.getcwd())
local prompt = require("dap_tools.prompt")
local original, previous = vim.ui.input, package.loaded["input-tools"]
local opts = {
  prompt = "Expression: ",
  hints = true,
  history = "dap.test",
  multiline = true,
  validate = function()
    return true
  end,
}
local captured, answer
package.loaded["input-tools"] = {
  input = function(options, callback)
    captured, answer = options, callback
    return { cancel = function() end }
  end,
}
local handle = prompt.request(opts, function() end)
assert(type(handle.cancel) == "function" and captured.vim_mode and captured.multiline)
assert(captured.history == "dap.test" and captured.validate == opts.validate)
assert(opts.vim_mode == nil)
package.loaded["input-tools"] = {}
vim.ui.input = function(options, callback)
  captured, answer = options, callback
end
prompt.request(opts, function() end)
assert(
  captured.prompt == opts.prompt
    and captured.history == nil
    and captured.multiline == nil
    and captured.validate == nil
    and captured.hints == nil
)
assert(opts.history == "dap.test" and opts.validate ~= nil)
vim.ui.input, package.loaded["input-tools"] = original, previous
print("prompt: optional input-tools, plain provider fallback and caller option ownership passed")
