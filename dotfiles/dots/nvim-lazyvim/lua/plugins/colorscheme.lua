local config = vim.env.XDG_CONFIG_HOME or (vim.env.HOME .. "/.config")
local current = config .. "/theme/current/"
local function read(name, default)
  local path = current .. name
  return vim.fn.filereadable(path) == 1 and vim.fn.readfile(path)[1] or default
end

local flavour = read("flavour", "mocha")
vim.o.background = flavour == "latte" and "light" or "dark"

local function apply_palette()
  local palette = vim.json.decode(read("palette.json", "{}"))
  local name = read("name", "dotfiles")
  if name == "tokyo-night" and pcall(vim.cmd.colorscheme, "tokyonight-night") then
    return
  else
    vim.cmd.colorscheme("default")
  end
  local groups = {
    Normal = { fg = palette.fg, bg = palette.bg },
    NormalFloat = { fg = palette.fg, bg = palette.surface },
    Visual = { fg = palette.bg, bg = palette.accent },
    Search = { fg = palette.bg, bg = palette.yellow },
    CursorLine = { bg = palette.surface },
    StatusLine = { fg = palette.fg, bg = palette.surface },
    Pmenu = { fg = palette.fg, bg = palette.surface },
    PmenuSel = { fg = palette.bg, bg = palette.accent },
  }
  for role, names in pairs({
    accent = { "Title", "CursorLineNr", "Directory", "MatchParen" },
    muted = { "Comment", "LineNr", "NonText", "WinSeparator" },
    green = { "String", "DiagnosticOk", "Added" },
    red = { "Error", "DiagnosticError", "Removed" },
    purple = { "Keyword", "Statement", "PreProc" },
    blue = { "Function", "DiagnosticInfo", "Changed" },
    cyan = { "Type", "Special", "Operator" },
    yellow = { "Constant", "Number", "DiagnosticWarn" },
    fg = { "Identifier" },
  }) do
    for _, group in ipairs(names) do
      groups[group] = { fg = palette[role] }
    end
  end
  for group, attrs in pairs(groups) do
    vim.api.nvim_set_hl(0, group, attrs)
  end
  vim.g.colors_name = "dotfiles-" .. name
end

return {
  {
    "catppuccin/nvim",
    name = "catppuccin",
    opts = { flavour = flavour, transparent_background = true },
  },
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = vim.fn.filereadable(current .. "custom") == 1 and apply_palette or "catppuccin-" .. flavour,
    },
  },
}
