local path = vim.fn.stdpath("config") .. "/noctalia.json"
local theme = {}
if vim.fn.filereadable(path) == 1 then
  local ok, data = pcall(function()
    return vim.json.decode(table.concat(vim.fn.readfile(path), "\n"))
  end)
  if ok and type(data) == "table" and type(data.palette) == "table" then
    theme = data
  end
end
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
