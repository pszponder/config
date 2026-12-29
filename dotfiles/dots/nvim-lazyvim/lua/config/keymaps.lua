-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

vim.keymap.set("n", "<leader>bR", "<cmd>checktime %<cr>", {
  desc = "Check current file for changes on disk",
})

local terminal_modes = { "n", "t" }
vim.keymap.set(terminal_modes, "<C-,>", function()
  Snacks.terminal.focus(nil, { cwd = LazyVim.root(), count = 1 })
end, { desc = "Terminal (Root Dir)" })

local function floating_terminal()
  -- Snacks uses count to distinguish terminal sessions in the same directory.
  Snacks.terminal.focus(nil, {
    cwd = LazyVim.root(),
    count = 2,
    win = { position = "float", border = "rounded" },
  })
end

vim.keymap.set(terminal_modes, "<C-/>", floating_terminal, { desc = "Floating Terminal (Root Dir)" })
vim.keymap.set(terminal_modes, "<C-_>", floating_terminal, { desc = "which_key_ignore" })
