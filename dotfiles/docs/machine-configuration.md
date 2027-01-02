# Machine configuration

## Shell and tools

Open a new Bash, Zsh or Fish session to load vi bindings and available integrations.

| Tool | Behavior |
| --- | --- |
| Neovim | `NVIM_APPNAME=nvim-lazyvim` selects LazyVim. First launch downloads plugins. |
| Vim | `~/.vimrc` takes priority over [~/.vim/vimrc](../dots/vim/vimrc). Press Esc twice to clear search highlighting. |
| Bat | `theme set` rebuilds the theme cache. After installing Bat, run `theme refresh`. |
| Container shell | `dsh` opens a local shell on cancellation or when no containers are running. Use `exit` to return. |

## Colors

Run `theme toggle`, or press Super+Alt+T on Noctalia, to switch between light and dark variants of the active theme. Unpaired themes switch to the default for the opposite mode. Run `theme menu`, or press Super+Shift+T, to pick any theme. The switch covers CLI tools, LazyVim, Ghostty, VS Code, GTK light or dark mode, browser toolbars, and Noctalia's palette and wallpaper. See [colour themes](theming.md) for the available themes and the apps they cover.

## System updates

On NixOS, `update` (alias `up`) refreshes the shared flake lock before asking to activate the local host. Declining activation leaves the lock file changed. See [NixOS maintenance](../../nixconfig/docs/maintenance.md).

Other systems use [Topgrade](https://github.com/topgrade-rs/topgrade). The Linux profile installs it. Preview upgrades with this command on non-NixOS systems only.

```sh
update --dry-run
```

## Nerd Fonts

Non-NixOS Linux workstations get Caskaydia Code, Caskaydia Mono, JetBrains Mono and Symbols Only. The installer verifies [release](https://github.com/ryanoasis/nerd-fonts/releases/latest) checksums and stores each version under `${XDG_DATA_HOME:-$HOME/.local/share}/fonts`.

To repeat just the font step, ensure Bash, curl, GNU coreutils, jq, tar and xz are available. The installer refreshes the cache when `fc-cache` is present.

```sh
cd ~/repos/github/pszponder/config
just dots fonts
```

## Git and SSH

Generate missing keys from the repository root. Existing key paths are skipped. Check incomplete pairs before retrying.

```sh
cd ~/repos/github/pszponder/config
just dots ssh
cat ~/.ssh/github/pszponder/personal.pub
```

Register only the public key with GitHub. Repositories under `~/repos/github/pszponder/` use this identity. Check for overrides in `~/.gitconfig` and verify the account before changing the remote.

```sh
git config --show-origin --get core.sshCommand
ssh -T -i ~/.ssh/github/pszponder/personal -o IdentitiesOnly=yes git@github.com
```

Once GitHub identifies the expected account, switch this checkout to SSH.

```sh
just remote-ssh
```

For a server connection, substitute your username and hostname.

```sh
ssh -i ~/.ssh/default user@host
```

[SSH client setup](ssh-setup.md) · [Multiple Git identities](git-ssh-setup.md) · [SSH server setup](ssh-setup-server.md)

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

Create an additional identity under `~/.ssh` without loading it into an agent or copying its public key.

```sh
sshkeygen -t ed25519 -n id_project -A -q
```

Use `-d` for another directory, `-a` to load the key into an agent, or omit `-q` for clipboard support. Run `sshkeygen -h` for all options.

## Find files and directories in the terminal

From the repository root, run `just dots apply` to install new files such as the `frg` helper. Then run `reload` or start a new Bash, Zsh or Fish session. The pickers require fzf. Type to filter, use the arrow keys to move, press Enter to select, or press Esc to cancel.

| Command | Workflow |
| --- | --- |
| `Ctrl+T` | Insert a file or directory path into the command line. Type `git diff -- `, then press `Ctrl+T` and select a file. Press Enter again at the prompt to run the command. |
| `ff [query ...]` | Search filenames with a `bat` preview and print the selected path. Try `ff readme` to prefill the filter. |
| `frg PATTERN` | Search file contents under the current directory with ripgrep, preview the match with `bat`, and open Neovim at the selected line. Quote patterns containing spaces. |
| `fedit` | Pick a file and open it in Neovim. Press `Ctrl+X Ctrl+F` to open the picker from the prompt. |
| `fcd` | Pick a directory under the current directory and switch to it. |
| `fhome` | Search for a file under your home directory and print the selected path. |
| `fopen` | Pick a file and open it in the default desktop app. |
| `gwt` | Pick a Git worktree and switch to it. |

Use `frg 'set -gx EDITOR'` to find a shell setting. Ripgrep interprets the pattern as a regular expression and skips hidden and ignored files by default. Once the results appear, type a filename or more text to narrow the list.

For filename searches that include hidden files while respecting ignore rules, pipe the file list into `ff`.

```sh
rg --files --hidden -g '!.git' | ff
```

The `Ctrl+T` integration uses fzf 0.48 or newer. `frg` needs ripgrep, `bat`, Neovim, and a recent fzf with support for `become` and `--with-shell`.

## Shell startup order

- Bash and Zsh read [env.sh](../dots/shell/env.sh) before checking for an interactive session. Interactive sessions load mise, then [functions.sh](../dots/shell/functions.sh) and its aliases.
- Fish sets defaults in [config.fish](../dots/fish/config.fish) and imports the shared aliases as Fish aliases or abbreviations.
- All three take fzf colours from the current theme's `fzf.opts`. When changing environment variables, check both startup paths.
