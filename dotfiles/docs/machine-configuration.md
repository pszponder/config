# Machine configuration

## Shell and tools

- **Shell and editor.** Open a new Bash, Zsh, or Fish session to load vi bindings and integrations for mise, Starship, Atuin, and zoxide when those commands are available. The shell sets `NVIM_APPNAME=nvim-lazyvim`. LazyVim downloads plugins on first launch.
- **Vim.** Mise links files from `dots/vim/` into `~/.vim/`. Vim checks `~/.vimrc` first, then [`~/.vim/vimrc`](../dots/vim/vimrc). The repo config sets four-space indentation, smart-case search, and line numbers. Press Esc twice to clear search highlighting. LazyVim stays the default editor.
- **Container shells.** Run `dsh` to pick a running Podman or Docker container with fzf. Canceling or finding no containers opens a new local shell. Run `exit` to return to the previous shell.
- **Bat.** The Linux profile installs Bat through mise. Bootstrap builds the theme cache after installation. On any profile, `mise dot apply` rebuilds the cache when the theme is present and `bat` or `batcat` is available. Run it after editing the theme.

## CLI colors

Bat, Delta and fzf use the terminal’s ANSI colors, including over SSH. LazyVim defaults to Mocha when its generated palette is missing or unreadable.

Mise seeds writable Catppuccin copies at `~/.config/atuin/themes/noctalia.toml` and `~/.config/btop/themes/noctalia.theme`. These filenames let the same CLI configs work on servers and desktops. Noctalia can overwrite the copies when enabled. Reapplying dotfiles preserves existing themes and restores missing files.

## Noctalia colors

Open **Super+Ctrl+W** and choose **Dynamic** (the color wheel) to generate Material You colors from the wallpaper. Press **Super+Ctrl+Alt+R** to try the next image. For a fixed palette, choose Catppuccin Mocha or Latte, Gruvbox Dark or Light, or Tokyo Night or Day.

| Shortcut | Action |
| --- | --- |
| `Super+Ctrl+W` | Open the [Theme Switcher](https://noctalia.dev/plugins/community/theme-switcher) menu |
| `Super+Ctrl+Alt+W` | Browse or add wallpapers for the last theme selected in the theme menu |
| `Super+Ctrl+Alt+R` | Cycle within that collection |
| `Super+Alt+W` | Open Noctalia’s native wallpaper picker |
| `Super+Alt+R` | Cycle globally through Noctalia wallpapers |
| `Super+Alt+T` | Toggle light and dark mode |

Each curated theme starts with one image. [Noctalia favorites](https://docs.noctalia.dev/noctalia/v5.8.0/desktop/wallpaper/#favorites) set the mode and palette for those paths. Theme Switcher 0.2.1 does not store the mode itself. Dynamic uses `m3-tonal-spot` and separate copies in `~/Pictures/wallpapers/dynamic/` so the curated presets do not override it. The six Dynamic favorites keep the generated palette and select light mode for Latte, Gruvbox Light and Tokyo Day, or dark mode for Mocha, Gruvbox Dark and Tokyo Night. Selecting a built-in theme changes the global palette, so select Dynamic again to resume automatic colors.

### Add and share wallpapers

Put a PNG, JPEG or WebP directly in `~/Pictures/wallpapers/dynamic/`. Select Dynamic and use **Super+Ctrl+Alt+R**. The shortcut scans the folder each time. The plugin’s own panel refreshes its cached list at the next Noctalia start. The systemd user service runs the scan before startup. For a manually launched shell, run `theme-collection sync` before starting it.

For new Dynamic images the [wallpaper hook](../dots/noctalia/wallpaper-mode.sh) uses ImageMagick to sample a grayscale thumbnail. A mean brightness of 50% or more selects light mode. This changes the global mode, so other unpinned images inherit it. To override the estimate, select the image in the native picker, choose the wallpaper palette, `m3-tonal-spot` and the desired mode, then star it. Saved modes take precedence.

Use a folder named after a theme ID for a curated collection, such as `~/Pictures/wallpapers/gruvbox-dark/`. The other built-in IDs are `gruvbox-light`, `catppuccin-mocha`, `catppuccin-latte`, `tokyo-night` and `tokyo-day`. Keep images outside those folders if you prefer to manage them manually with **Add wallpaper**. Moving a file out of its managed folder removes it from that folder’s collection on the next scan.

To share additions across workstations, put them under `dotfiles/dots/wallpapers/<theme-id>/` in the repo. Commit and sync the checkout, then run `mise dot apply` on each workstation. For removed files, preview stale links with `mise dot apply --prune --dry-run`. The catalog keeps each host’s active wallpaper, local additions and custom cards. Avoid committing the generated catalog because it contains absolute paths.

If previously saved favorites hide new presets, check `noctalia config export merged --credentials omit`. A favorite list in the state directory’s `settings.toml` overrides the entire list from the dotfiles. Back up any custom entries before reconciling the lists.

### Theme Switcher setup

The Noctalia profile enables the community plugin. If it is missing on a new desktop, run `noctalia msg plugins update community`, then `noctalia msg config-reload`. Check `noctalia msg plugins list`. The native picker works independently. Install ImageMagick on non-NixOS desktops for thumbnail previews and brightness detection. Without it, unpinned wallpapers use the global mode.

The [import script](../dots/noctalia/seed-themes.sh) uses jq to merge [initial presets](../dots/noctalia/themes.jq) once into `$XDG_STATE_HOME/noctalia/plugins/data/theblackdon/theme-switcher/themes.json` (under `~/.local/state` by default). It backs up an existing catalog next to the file, preserves custom entries and updates the two original Catppuccin paths. Subsequent applies preserve card edits and deletions and refresh folder membership. To reimport missing presets, close the shell first, remove the adjacent `.dotfiles-v2` and legacy `.dotfiles-v1` markers if present and run `mise dot apply`.

### Application integrations

The [template list](../dots/noctalia/config.toml) connects Ghostty, btop, Luciole, Umbriel, Firefox, VS Code, Atuin and LazyVim. Bat and Delta use the terminal's ANSI colors.

On a new desktop, install the VS Code extension with `code --install-extension noctalia.noctaliatheme@0.0.5`. The community template writes to that version's extension directory. After linking the dotfiles, run `noctalia msg config-reload` and `noctalia msg templates-apply`. The first run downloads the VS Code template. The local Pywalfox template follows the active light or dark surface.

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
