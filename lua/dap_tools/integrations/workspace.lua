-- Optional workspace-tools adapter. Requiring this module loads no workspace module.
local M = {}

local group = "DapToolsWorkspace"
local handle

local function available()
  local workspace = package.loaded.workspace_tools
  if type(workspace) == "table" and type(workspace.register_session_provider) == "function" then
    return workspace
  end
end

local function provider()
  return {
    name = "dap-tools",
    priority = 100,
    before_capture = function()
      if not package.loaded["dap_tools.ui"] then
        return
      end
      local ui = require("dap_tools.ui")
      local snapshot = ui.snapshot()
      if snapshot.open then
        ui.close()
      end
      return snapshot
    end,
    after_capture = function(ctx, snapshot)
      if snapshot and snapshot.open and ctx.reason ~= "exit_save" and package.loaded["dap_tools.ui"] then
        pcall(require("dap_tools.ui").open, snapshot.section, false)
      end
    end,
    before_restore = function()
      if package.loaded["dap_tools.ui"] then
        require("dap_tools.ui").close()
      end
    end,
  }
end

function M.setup()
  pcall(vim.api.nvim_del_augroup_by_name, group)
  local workspace = available()
  if workspace then
    if not handle then
      local ok, result = pcall(workspace.register_session_provider, provider())
      if ok then
        handle = result
      end
    end
    return
  end

  vim.api.nvim_create_autocmd("User", {
    group = vim.api.nvim_create_augroup(group, { clear = true }),
    pattern = "WorkspaceToolsReady",
    once = true,
    callback = function()
      if handle then
        return
      end
      local loaded = available()
      if loaded then
        local ok, result = pcall(loaded.register_session_provider, provider())
        if ok then
          handle = result
        end
      end
    end,
  })
end

function M.dispose()
  if handle then
    pcall(handle.remove, handle)
    handle = nil
  end
  pcall(vim.api.nvim_del_augroup_by_name, group)
end

return M
