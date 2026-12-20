# Machine configuration

## Shell and tools

- **Shell and editor.** Open a new Bash, Zsh, or Fish session to load vi bindings and integrations for mise, Starship, Atuin, and zoxide when those commands are available. The shell sets `NVIM_APPNAME=nvim-lazyvim`. LazyVim downloads plugins on first launch.
- **Vim.** Mise links files from `dots/vim/` into `~/.vim/`. Vim checks `~/.vimrc` first, then [`~/.vim/vimrc`](../dots/vim/vimrc). The repo config sets four-space indentation, smart-case search, and line numbers. Press Esc twice to clear search highlighting. LazyVim stays the default editor.
- **Container shells.** Run `dsh` to pick a running Podman or Docker container with fzf. Canceling or finding no containers opens a new local shell. Run `exit` to return to the previous shell.
- **Bat.** The Linux profile installs Bat through mise. Bootstrap builds the theme cache after installation. On any profile, `mise dot apply` rebuilds the cache when the theme is present and `bat` or `batcat` is available. Run it after editing the theme.

## Noctalia colors

Press **Super+Alt+W** to open Noctalia's wallpaper picker. The Catppuccin, Gruvbox, and Tokyo Night favorites apply their matching wallpaper, palette, and light or dark mode together. **Super+Alt+R** advances to the next wallpaper.

To add another preset, put the image in `~/Pictures/wallpapers`, select it in the picker, and set the desired palette and mode with the picker's Theme and Colors controls. Star the active image to save those settings with it. See [Noctalia wallpaper favorites](https://docs.noctalia.dev/noctalia/v5.8.0/desktop/wallpaper/#favorites).

The [template list](../dots/noctalia/config.toml) connects Ghostty, btop, Luciole, Umbriel, Firefox, VS Code, Atuin and LazyVim. Bat and Delta use the terminal's ANSI colors.

On a new desktop, install the VS Code extension with `code --install-extension noctalia.noctaliatheme@0.0.5`. The community template writes to that version's extension directory. After linking the dotfiles, run `noctalia msg config-reload` and `noctalia msg templates-apply`. The first run downloads the VS Code and Pywalfox templates.

The NixOS Firefox policy installs Pywalfox. Restart Firefox after applying the policy and templates so the extension can connect to Noctalia. Reopen Neovim to read the generated palette. If VS Code still shows the previous colors, run **Developer: Reload Window**.

## System updates

Run `update` or its shell alias `up`. On NixOS, the command refreshes `flake.lock` in `~/repos/github/pszponder/config/nixconfig` and then asks before rebuilding and activating the configuration named after the local hostname. If you decline, the lock file stays updated.

On other systems, `update` runs [Topgrade](https://github.com/topgrade-rs/topgrade) and forwards any arguments. The mise Linux profile installs Topgrade. On other platforms, install Topgrade and put it on your `PATH`. Run `update --dry-run` to preview the upgrades Topgrade would run.

## Nerd Fonts

Bootstrap installs Caskaydia Code, Caskaydia Mono, JetBrains Mono, and Symbols Only for the current user on non-NixOS Linux. Each run checks the [latest stable Nerd Fonts release](https://github.com/ryanoasis/nerd-fonts/releases/latest). It verifies the archive checksums and installs each new release in its own directory under `${XDG_DATA_HOME:-$HOME/.local/share}/fonts`.

To install the fonts separately from a checkout, run `mise run --skip-tools bootstrap-fonts`. The installer uses Bash, curl, GNU coreutils, jq, tar, and xz. It refreshes the font cache when `fc-cache` is available. On apt-based Linux, `mise bootstrap packages apply` installs curl, xz, and fontconfig. On Fedora, bootstrap installs xz and fontconfig and uses the system’s curl or curl-minimal. Run `mise install jq` to install jq separately.

## Git and SSH

- **Git and SSH.** To generate missing keys separately, run `mise run bootstrap-ssh` from the checkout. Register `~/.ssh/github/pszponder/personal.pub` with GitHub. The managed Git config automatically selects that key for repos under `~/repos/github/pszponder/`. Run `just remote-ssh` from the repository root to switch this checkout’s origin to SSH once SSH authentication is configured for it. Existing `~/.gitconfig` settings can override the managed Git config. [SSH client setup](ssh-setup.md) · [Git with multiple SSH keys](git-ssh-setup.md)

  The helper skips existing keys. For a server connection, select the default key with `ssh -i ~/.ssh/default user@host`. To verify GitHub setup from a repo under `~/repos/github/pszponder/`, use these checks.

  ```sh
  git config --show-origin --get core.sshCommand
  ssh -T -i ~/.ssh/github/pszponder/personal -o IdentitiesOnly=yes git@github.com
  ```
