# Machine configuration

## Shell and tools

- **Shell and editor.** Open a new Bash, Zsh, or Fish session to load vi bindings and integrations for mise, Starship, Atuin, and zoxide when those commands are available. The shell sets `NVIM_APPNAME=nvim-lazyvim`. LazyVim downloads plugins on first launch.
- **Vim.** Mise links files from `dots/vim/` into `~/.vim/`. Vim checks `~/.vimrc` first, then [`~/.vim/vimrc`](../dots/vim/vimrc). The repo config sets four-space indentation, smart-case search, and line numbers. Press Esc twice to clear search highlighting. LazyVim stays the default editor.
- **Container shells.** Run `dsh` to pick a running Podman or Docker container with fzf. Canceling or finding no containers opens a new local shell. Run `exit` to return to the previous shell.
- **Bat.** The Linux profile installs Bat through mise. Bootstrap builds the theme cache after installation. On any profile, `mise dot apply` rebuilds the cache when the theme is present and `bat` or `batcat` is available. Run it after editing the theme.

## Colors

Shared CLI tools and LazyVim use Catppuccin Mocha. On workstations, install the Catppuccin theme and icon extensions for VS Code. Ghostty follows the system appearance with Mocha for dark mode and Latte for light mode.

Noctalia uses its built-in Catppuccin theme. Press Super+Alt+T to switch modes and match the wallpaper. The NixOS Firefox policy installs Catppuccin Mocha Mauve.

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

## Personal commands

Mise links [these commands](../dots/bin) into `~/.local/bin`. Keep the checkout available because the links and shared libraries resolve back to it.

| Command | Profile | Purpose and dependencies |
| --- | --- | --- |
| `dsh` | Base | Pick a Podman or Docker container with fzf, or open a local shell. |
| `sshkeygen` | Base | Create a named key using OpenSSH, flock and an interactive terminal. |
| `update` | Base | Run the NixOS Just recipes or pass arguments to Topgrade. |
| `browser` | Workstation | Resolve the HTTPS desktop entry with xdg-mime and launch it through GIO. |
| `terminal` | Workstation | Start the preferred terminal with xdg-terminal-exec. |
| `files` | Noctalia | Pass file or directory arguments to Luciole. |

For an additional identity, try `sshkeygen -t ed25519 -n id_project -A -q`. The default directory is `~/.ssh`. Use `-d` to choose another, `-a` to load the key into a running agent, or omit `-q` to allow copying the public key. Run `sshkeygen -h` for all options. The interactive command refuses occupied paths. The bootstrap SSH task skips existing pairs, including incomplete pairs. Inspect both files before retrying.

## Shell startup order

Bash and Zsh read [env.sh](../dots/shell/env.sh) before the interactive check. Interactive shells then load tool integrations, shared aliases, optional eza and bat aliases, and [functions.sh](../dots/shell/functions.sh). Fish sets its environment in [config.fish](../dots/fish/config.fish), reads the shared alias definitions and uses native functions. When changing an exported default, check both env.sh and config.fish. All three use [fzf.opts](../dots/shell/fzf.opts).
