-- Take the colour scheme from the current theme and follow `theme set` in
-- running sessions. The theme's neovim.lua is a lazy.nvim spec: bundled
-- themes name their own plugin, and other themes get aether.nvim with the
-- palette filled in. See dotfiles/docs/theming.md.
local config = vim.env.XDG_CONFIG_HOME or (vim.env.HOME .. "/.config")
local backend = vim.uv.fs_stat(config .. "/dotfiles/omarchy") and "omarchy" or "theme"
local state = vim.env.HOME .. "/.local/state/" .. backend .. "/current"
local theme_file = state .. "/theme/neovim.lua"

local fallback = {
  {
    "catppuccin/nvim",
    name = "catppuccin",
    priority = 1000,
    opts = { flavour = "mocha", transparent_background = true },
  },
  { "LazyVim/LazyVim", opts = { colorscheme = "catppuccin-mocha" } },
}

local function load_theme_specs()
  if vim.uv.fs_stat(theme_file) then
    local ok, specs = pcall(dofile, theme_file)
    if ok and type(specs) == "table" then
      return specs
    end
  end
  return fallback
end

local function theme_specs()
  local specs = load_theme_specs()
  for _, spec in ipairs(specs) do
    if spec[1] == "catppuccin/nvim" and type(spec.opts) == "table" then
      -- Match the Catppuccin ANSI colors in embedded terminals.
      spec.opts.term_colors = true
    end
  end
  return specs
end

if backend == "omarchy" then
  vim.api.nvim_create_autocmd("TermOpen", {
    group = vim.api.nvim_create_augroup("OmarchyTerminalPalette", { clear = true }),
    callback = function(event)
      local palette = io.open(state .. "/theme/ghostty.conf", "r")
      if not palette then
        return
      end
      for line in palette:lines() do
        local index, color = line:match("^%s*palette%s*=%s*(%d+)%s*=%s*(#%x%x%x%x%x%x)%s*$")
        if index and tonumber(index) < 16 then
          vim.b[event.buf]["terminal_color_" .. index] = color
        end
      end
      palette:close()
    end,
  })
end

-- Configure each plugin the theme names, then load its colour scheme.
local function apply(specs)
  local colorscheme
  for _, spec in ipairs(specs) do
    if spec[1] == "LazyVim/LazyVim" then
      colorscheme = spec.opts and spec.opts.colorscheme
    elseif spec.name and spec.opts then
      pcall(function()
        require("lazy").load({ plugins = { spec.name } })
        require(spec.name).setup(spec.opts)
      end)
    end
  end
  if colorscheme then
    pcall(vim.cmd.colorscheme, colorscheme)
  end
end

-- `theme set` rewrites theme.name last, after the new theme is in place.
local function watch()
  local handle = vim.uv.new_fs_event()
  if not handle or not vim.uv.fs_stat(state) then
    return
  end
  local pending = false
  handle:start(state, {}, function(_, filename)
    if filename ~= "theme.name" or pending then
      return
    end
    pending = true
    vim.defer_fn(function()
      pending = false
      apply(theme_specs())
    end, 200)
  end)
end

watch()

-- Keep both colour scheme plugins installed so a running session can switch to
-- either. The theme's own specs come last and take precedence.
local specs = {
  { "catppuccin/nvim", name = "catppuccin", lazy = true },
  { "omacom/aether.nvim", branch = "v3", name = "aether", lazy = true },
}
vim.list_extend(specs, theme_specs())
return specs
