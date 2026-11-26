local wez_pane_user_var = "wm__in_nvim_and_winNT"

local function set_user_var(b64_val)
  io.write(string.format("\x1b]1337;SetUserVar=%s=%s\x07", wez_pane_user_var, b64_val))
  io.flush()
end

local function on_enter()
  if vim.fn.has("win32") == 1 or vim.fn.has("win64") == 1 then
    set_user_var("MQ==") -- "1"
    vim.api.nvim_create_autocmd("VimLeavePre", {
      callback = function()
        set_user_var("MA==") -- "0"
      end,
    })
  end
end

if vim.v.vim_did_enter == 1 then
  on_enter()
else
  vim.api.nvim_create_autocmd("VimEnter", { once = true, callback = on_enter })
end
