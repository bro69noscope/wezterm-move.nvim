local WM = {}

local wezterm_directions = { h = "Left", j = "Down", k = "Up", l = "Right" }

local function wezterm_zoomed()
  local temp_dir = vim.env.TEMP or vim.env.TMPDIR or "/tmp"
  local zoom_file = temp_dir .. "/wezterm_zoom.txt"

  if vim.fn.filereadable(zoom_file) == 1 then
    local content = vim.fn.readfile(zoom_file)[1]
    local zoomed = content == "true"
    if zoomed and Logger then
      Logger.info("Zoom file is true, preventing wezterm move outside nvim")
    end
    return zoomed
  end
  return false
end

-- @param direction: string (h, j, k, l)
local function at_edge(direction)
  local win = vim.api.nvim_get_current_win()
  local cfg = vim.api.nvim_win_get_config(win)
  local anchor = cfg.win
  if cfg.relative == "win" and anchor and vim.api.nvim_win_is_valid(anchor) then
    win = anchor
  end

  return vim.api.nvim_win_call(win, function()
    return vim.fn.winnr() == vim.fn.winnr(direction)
  end)
end

local function wezterm_exec(cmd)
  local command = vim.deepcopy(cmd)
  if vim.fn.executable("wezterm.exe") == 1 then
    table.insert(command, 1, "wezterm.exe")
  else
    table.insert(command, 1, "wezterm")
  end
  table.insert(command, 2, "cli")
  return vim.fn.system(command)
end

-- @param direction: string (h, j, k, l)
local function send_key_to_wezterm(direction)
  wezterm_exec({ "activate-pane-direction", wezterm_directions[direction] })
end

-- @param direction: string (h, j, k, l)
WM.move = function(direction)
  if at_edge(direction) and not wezterm_zoomed() then
    send_key_to_wezterm(direction)
  else
    vim.cmd("wincmd " .. direction)
  end
end

return WM
