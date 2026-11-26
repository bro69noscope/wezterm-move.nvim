-- Standalone logger: append lines to a file in the nvim log dir.
local M = {}

M.file = vim.fn.stdpath("log") .. "/wezterm-move.log"
M.enabled = false -- `setup({ log = true })` sets it

---@param msg string
function M.info(msg)
  if not M.enabled then
    return
  end

  local file = io.open(M.file, "a")
  if not file then
    vim.notify("wezterm-move: cannot write to " .. M.file, vim.log.levels.WARN)
    return
  end

  file:write(string.format("[%s] %s\n", os.date("%Y-%m-%d %H:%M:%S"), msg))
  file:close()
end

-- Open the log file in a new tab.
function M.open()
  vim.cmd.tabnew(vim.fn.fnameescape(M.file))
end

return M
