-- WezTerm entry point: `wezterm.plugin.require` loads exactly this file.
if vim ~= nil then
  return -- nvim also sources `plugin/*.lua`
end

local wezterm = require("wezterm")

---@class WeztermMovePlugin
local M = {}

local function write_zoom_info(zoomed)
  local temp_dir = os.getenv("TEMP") or os.getenv("TMPDIR") or "/tmp"
  local zoom_file = temp_dir .. "/wm__pane_zoom_state.txt"
  local file = io.open(zoom_file, "w")

  if not file then
    wezterm.log_error("wezterm-move: failed to open zoom file for writing: " .. zoom_file)
    return
  end

  file:write(zoomed and "true" or "false")
  file:close()
end

local function active_pane_is_zoomed(pane)
  for _, pane_info in ipairs(pane:tab():panes_with_info()) do
    if pane_info.is_active then
      return pane_info.is_zoomed
    end
  end
  return false
end

---@param key string key to send to the pane, e.g. "h"
---@param mods string modifiers of `key`, e.g. "CTRL"
---@param action any WezTerm action to do when `should_send` is false
---@param should_send fun(pane: any, vars: table<string, string>): boolean
---@return any action_callback
local function passthrough(key, mods, action, should_send)
  return wezterm.action_callback(function(window, pane)
    local vars = pane:get_user_vars() or {}

    if should_send(pane, vars) then
      window:perform_action(wezterm.action.SendKey({ key = key, mods = mods }), pane)
    else
      window:perform_action(action, pane)
    end
  end)
end

---@alias WeztermMoveDirection "Left"|"Down"|"Up"|"Right"

---@class WeztermMoveOpts
---@field keys? table<WeztermMoveDirection, string> key per direction
---@field mods? string modifiers for the keys
---@field change_maximized? boolean move to another pane while the current pane is zoomed
---@field passthrough_vars? string[] more user vars that send the move keys to the pane when "1"

---@type WeztermMoveOpts
M.defaults = {
  keys = { Left = "h", Down = "j", Up = "k", Right = "l" },
  mods = "CTRL",
  change_maximized = false,
  passthrough_vars = {},
}

-- Fill the options that `opts` does not give from `M.defaults`. Missing directions in `opts.keys`
-- keep their default key.
---@param opts? WeztermMoveOpts
---@return WeztermMoveOpts
local function resolve(opts)
  opts = opts or {}
  local keys = {}
  for direction, key in pairs(M.defaults.keys) do
    keys[direction] = (opts.keys or {})[direction] or key
  end

  local change_maximized = opts.change_maximized
  if change_maximized == nil then
    change_maximized = M.defaults.change_maximized
  end

  return {
    keys = keys,
    mods = opts.mods or M.defaults.mods,
    change_maximized = change_maximized,
    passthrough_vars = opts.passthrough_vars or M.defaults.passthrough_vars,
  }
end

---@param direction WeztermMoveDirection
---@param opts? WeztermMoveOpts
function M.pane_nav(direction, opts)
  opts = resolve(opts)

  local vars_to_check = { "wm__in_nvim_and_winNT" }
  for _, name in ipairs(opts.passthrough_vars) do
    table.insert(vars_to_check, name)
  end

  local action = wezterm.action.ActivatePaneDirection(direction)
  return passthrough(opts.keys[direction], opts.mods, action, function(pane, vars)
    local stay_zoomed = active_pane_is_zoomed(pane) and not opts.change_maximized
    write_zoom_info(stay_zoomed)

    if stay_zoomed then
      return true
    end

    for _, name in ipairs(vars_to_check) do
      if vars[name] == "1" then
        return true
      end
    end
    return false
  end)
end

-- Add one move key per direction to `config.keys`.
---@param opts? WeztermMoveOpts
function M.apply_to_config(config, opts)
  opts = resolve(opts)
  config.keys = config.keys or {}
  for _, direction in ipairs({ "Left", "Down", "Up", "Right" }) do
    table.insert(config.keys, {
      key = opts.keys[direction],
      mods = opts.mods,
      action = M.pane_nav(direction, opts),
    })
  end
end

return M
