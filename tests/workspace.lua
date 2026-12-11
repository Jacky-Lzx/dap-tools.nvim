vim.opt.rtp:prepend(vim.fn.getcwd())
local dap_tools = require("dap_tools")
local integration = require("dap_tools.integrations.workspace")

local registered, removed = nil, false
local fake = {
  register_session_provider = function(provider)
    registered = provider
    return {
      remove = function()
        removed = true
      end,
    }
  end,
}
local closed, opened = 0, nil
local fake_ui = {
  snapshot = function()
    return { open = true, section = "scopes" }
  end,
  close = function()
    closed = closed + 1
  end,
  open = function(section, focus)
    opened = { section = section, focus = focus }
  end,
}
package.loaded["dap_tools.ui"] = fake_ui
package.loaded.workspace_tools = fake
integration.dispose()
integration.setup()
assert(registered and registered.name == "dap-tools", "workspace provider was not registered")
assert(type(registered.before_capture) == "function" and type(registered.after_capture) == "function")

local snapshot = registered.before_capture({ reason = "manual_save" })
assert(closed == 1, "debug panel was not closed before capture")
registered.after_capture({ reason = "manual_save" }, snapshot)
assert(opened and opened.section == "scopes" and opened.focus == false, "debug panel was not reopened")
opened = nil
registered.after_capture({ reason = "exit_save" }, snapshot)
assert(opened == nil, "debug panel must stay closed for exit saves")
registered.before_restore({ reason = "manual_restore" })
assert(closed == 2, "debug panel was not closed before restore")

integration.dispose()
assert(removed, "workspace provider handle was not removed")
assert(vim.fn.exists("#DapToolsWorkspace") == 0, "workspace integration augroup leaked")

-- Load-order handshake: workspace-tools may load after dap-tools.
package.loaded.workspace_tools = nil
registered, removed = nil, false
integration.setup()
assert(vim.fn.exists("#DapToolsWorkspace") == 1, "workspace ready listener was not installed")
package.loaded.workspace_tools = fake
vim.api.nvim_exec_autocmds("User", { pattern = "WorkspaceToolsReady" })
assert(registered and registered.name == "dap-tools", "WorkspaceToolsReady did not register the provider")
integration.dispose()
assert(removed, "workspace ready provider was not removed")

-- dap_tools.setup owns the integration lifecycle.
package.loaded.workspace_tools = fake
registered, removed = nil, false
dap_tools.setup({})
assert(registered and registered.name == "dap-tools", "dap_tools.setup did not register the provider")
dap_tools.dispose()
assert(removed, "dap_tools.dispose did not remove the provider")

package.loaded.workspace_tools = nil
package.loaded["dap_tools.ui"] = nil
print("dap-tools.nvim: optional workspace panel provider lifecycle passed")
vim.cmd("qa!")
