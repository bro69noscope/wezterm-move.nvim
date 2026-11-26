# wezterm-move.nvim

Move between nvim windows and [WezTerm](https://wezterm.com/) panes with the same keys.

Like [smart-splits.nvim](https://github.com/mrjones2014/smart-splits.nvim), but:

- only for WezTerm
- faster on Windows (in my experience, `smart-splits` hangs at the edges)
- capable of letting the hotkeys pass through to `smart-splits`, `tmux`, and such in WSL

## Features

- Move between nvim windows and WezTerm panes with the same keys (default: `CTRL` + `h`/`j`/`k`/`l`).
- Move to the next WezTerm pane from a float that is relative to a window. Example & main use case:
  the [snacks.nvim explorer](https://github.com/folke/snacks.nvim/blob/main/docs/explorer.md) is a
  float, and you can go from it straight to the next pane.
- Choose what the keys do in a zoomed pane: stay in the pane (default), or unzoom and move to the
  next pane.

## Installation and configuration

### nvim, with lazy.nvim

```lua
return {
  "bro69noscope/wezterm-move.nvim",
  lazy = false, -- the plugin must set the WezTerm user var at startup
  keys = {
    { "<c-h>", function() require("wezterm-move").move("h") end },
    { "<c-j>", function() require("wezterm-move").move("j") end },
    { "<c-k>", function() require("wezterm-move").move("k") end },
    { "<c-l>", function() require("wezterm-move").move("l") end },
  },
}
```

### WezTerm

In your WezTerm config:

```lua
local wezterm = require("wezterm")
local config = wezterm.config_builder()

-- ... your config, including `config.keys = { ... }`

local wezmove = wezterm.plugin.require("https://github.com/bro69noscope/wezterm-move.nvim")
wezmove.apply_to_config(config, {
  keys = { Left = "h", Down = "j", Up = "k", Right = "l" },
  mods = "CTRL",
  change_maximized = false, -- true: unzoom and move to the next pane
  passthrough_vars = {}, -- see "Passthrough vars"
})

return config
```

The values above are the defaults. You can leave out any of them.

`apply_to_config` adds its keys to `config.keys`. Call it after you set `config.keys`: an
assignment such as `config.keys = { ... }` after the call removes the move keys.


#### If you basically only use WezTerm for nvim on Windows, this is all you need to do and know.

<details>
<summary>Expand if you also use WSL or other programs runnig in a single pane who use `c-hjkl` in
WezTerm </summary>

## Passthrough vars

WezTerm binds the move keys itself. This means that, in a pane, a move key goes to WezTerm, and the
program in the pane does not get it.

We can work around it in these ways:

- nvim on Windows: this plugin sets the WezTerm user var `wm__in_nvim_and_winNT` while nvim runs.
  WezTerm then sends the keys to nvim. This is already working as is.
- For any other program that needs to receive the `c-hjkl` keys, we will set an user var ourselves
  and give it names to `passthrough_vars` -> When that variable value becomes `"1"`, WezTerm will
  now send the "raw" `c-hjkl` keys to that pane instead of trying to move panes.


`SetUserVar` is scoped to the current WezTerm pane. A program sets a user var with this escape sequence. The value is in base64:

```
OSC 1337 ; SetUserVar=<name>=<base64 value> BEL
```

### Example: WSL

This plugin sets its user var only for nvim on Windows. It does not handle WSL, tmux or other
programs. Thus, in a WSL pane, WezTerm keeps the move keys, and nvim or tmux in WSL does not get
them.

To send the keys to WSL, set a passthrough var when a WSL shell starts. In the case where you launch
wsl and enter zsh, put some variation of this in your `~/.zshrc`:

```zsh
# WSL sets `WSL_DISTRO_NAME` in every WSL shell
if [[ -n "$WSL_DISTRO_NAME" ]]; then
  # in_wsl = "1" (base64 "MQ==")
  printf "\033]1337;SetUserVar=%s=%s\007" in_wsl "$(echo -n 1 | base64)"

  # in_wsl = "0" (base64 "MA==") when the shell exits
  zshexit() {
    printf "\033]1337;SetUserVar=%s=%s\007" in_wsl "MA=="
  }
fi
```

Then, give the name of the var to WezTerm:

```lua
wezmove.apply_to_config(config, { passthrough_vars = { "in_wsl" } })
```

Now the move keys in a WSL pane will reach WSL as regular keypresses. You can then use
[smart-splits.nvim](https://github.com/mrjones2014/smart-splits.nvim) in your WSL config to move
between nvim and tmux with the same keys. This is the setup that I use.

</details>

## Inspiration and thanks

- [wezterm-move.nvim](https://github.com/letieu/wezterm-move.nvim) by @letieu: the original
  plugin, which this one is a fork of
- [smart-splits.nvim](https://github.com/mrjones2014/smart-splits.nvim) by @mrjones2014
