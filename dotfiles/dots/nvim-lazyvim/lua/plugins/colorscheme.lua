local path = vim.fn.stdpath("config") .. "/noctalia.json"
local theme = vim.fn.filereadable(path) == 1 and vim.json.decode(table.concat(vim.fn.readfile(path), "\n")) or {}
local flavour = theme.mode == "light" and "latte" or "mocha"

return {
  {
    "catppuccin/nvim",
    name = "catppuccin",
    opts = {
      flavour = flavour,
      color_overrides = { all = theme.palette or {} },
      transparent_background = true,
    },
  },
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = "catppuccin-" .. flavour,
    },
  },
}
