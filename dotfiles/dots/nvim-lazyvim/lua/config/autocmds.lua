-- Autocmds are automatically loaded on the VeryLazy event
-- Default autocmds that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/autocmds.lua
--
-- Add any additional autocmds here
-- with `vim.api.nvim_create_autocmd`
--
-- Or remove existing autocmds by their group name (which is prefixed with `lazyvim_` for the defaults)
-- e.g. vim.api.nvim_del_augroup_by_name("lazyvim_wrap_spell")

vim.api.nvim_create_autocmd({ "InsertEnter", "InsertLeave" }, {
  group = vim.api.nvim_create_augroup("relative_numbers_on_insert", { clear = true }),
  desc = "Use absolute line numbers in Insert mode",
  callback = function(event)
    if vim.wo.number then
      vim.wo.relativenumber = event.event == "InsertLeave"
    end
  end,
})

vim.api.nvim_create_autocmd("CursorHold", {
  group = vim.api.nvim_create_augroup("diagnostic_preview", { clear = true }),
  desc = "Show diagnostics for the current line in a wrapped preview",
  callback = function(event)
    vim.diagnostic.open_float({
      bufnr = event.buf,
      scope = "line",
      focus = false,
      max_width = math.max(1, vim.api.nvim_win_get_width(0) - 2),
    })
  end,
})
