-- Bootstrap the plugin manager before importing LazyVim and local overrides.
-- Keep the checkout in Neovim's data directory so configuration links stay read-only.
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local lazyrepo = "https://github.com/folke/lazy.nvim.git"
  local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo({
      { "Failed to clone lazy.nvim:\n", "ErrorMsg" },
      { out, "WarningMsg" },
      { "\nPress any key to exit..." },
    }, true, {})
    vim.fn.getchar()
    os.exit(1)
  end
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  spec = {
    -- add LazyVim and import its plugins
    { "LazyVim/LazyVim", version = "*", import = "lazyvim.plugins" },
    {
      "neovim/nvim-lspconfig",
      opts = {
        diagnostics = {
          virtual_text = false,
          virtual_lines = false,
        },
        servers = vim.tbl_extend("force", {
          oxlint = {
            root_dir = function(bufnr, on_dir)
              local markers = { ".oxlintrc.json", ".oxlintrc.jsonc", "oxlint.config.ts", "oxlint.config.mts" }
              local git_root = vim.fs.root(bufnr, ".git")
              local root = (git_root and vim.fs.root(git_root, markers)) or vim.fs.root(bufnr, markers)
              local filetype = vim.bo[bufnr].filetype
              if not root and (filetype == "typescript" or filetype == "typescriptreact") then
                root = vim.fs.root(bufnr, { "tsconfig.json", "package.json" })
              end
              if root then
                on_dir(root)
              end
            end,
          },
        }, vim.fn.executable("nixd") == 1 and {
          nil_ls = { enabled = false },
          nixd = { mason = false },
        } or {}),
      },
    },
    -- import/override with your plugins
    { import = "plugins" },
  },
  defaults = {
    -- By default, only LazyVim plugins will be lazy-loaded. Your custom plugins will load during startup.
    -- If you know what you're doing, you can set this to `true` to have all your custom plugins lazy-loaded by default.
    lazy = false,
    -- It's recommended to leave version=false for now, since a lot the plugin that support versioning,
    -- have outdated releases, which may break your Neovim install.
    version = false, -- always use the latest git commit
    -- version = "*", -- try installing the latest stable version for plugins that support semver
  },
  install = { colorscheme = { "catppuccin-mocha", "habamax" } },
  checker = {
    enabled = true, -- check for plugin updates periodically
    notify = false, -- notify on update
  }, -- automatically check for plugin updates
  performance = {
    rtp = {
      -- disable some rtp plugins
      disabled_plugins = {
        "gzip",
        -- "matchit",
        -- "matchparen",
        -- "netrwPlugin",
        "tarPlugin",
        "tohtml",
        "tutor",
        "zipPlugin",
      },
    },
  },
})
