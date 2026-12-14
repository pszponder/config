# Dotfiles

## Deploy on a machine

Download and run the setup script in a terminal:

```sh
curl -fsSL https://raw.githubusercontent.com/pszponder/dotfiles/main/install.sh | bash
```

The script clones the repo into `~/repos/github/pszponder/dotfiles` and runs `bootstrap.sh` there. If you already have a checkout, run `./bootstrap.sh` from it.

Bootstrap creates `~/repos/github`, `~/resources`, and `~/scratch`, installs the active profile’s packages and tools, then prompts for passphrases for any missing SSH keys. The final hook installs Nerd Fonts on non-NixOS Linux.

If mise is missing, the script asks to install it with `curl` (normally at `~/.local/bin/mise`), even for a preview. On NixOS you can install mise through your system configuration. The script offers to move conflicting mise configs, including an old directory symlink, to a sibling `mise.backup.*` directory.

To restore missing global profile links and apply dotfiles, run `mise dot apply` from the trusted checkout.

Bootstrap offers to move conflicting `~/.bashrc` and `~/.zshrc` files to a new `~/.shell-config.backup.*` directory before installing the repository's versions. If an older installer already stopped at a shell file conflict, move the reported file to a backup and rerun `./bootstrap.sh` from the existing checkout.

## Repository configuration

### Betterleaks Git hooks

The hooks scan staged changes before commits and history before pushes. Use the setup command for your development environment.

#### Nix with devenv

From the checkout, start the development shell.

```sh
devenv shell
```

Entering the shell installs both Git hooks and provides Betterleaks through Nix. See [Running on Nix](#running-on-nix) for the rest of the development setup.

#### Standalone hooks with mise

```sh
mise run setup-git-hooks
```

If you’re setting up the hooks before installing the rest of the Linux profile’s tools, use:

```sh
mise run --skip-tools setup-git-hooks
```

The task uses Betterleaks from your shell when available, or installs it through mise. It stops if either hook already exists or Git uses a custom `core.hooksPath`. To disable the standalone hooks, remove the `pre-commit` and `pre-push` symlinks created by the task from the directory reported at setup.

#### Manual scans

Betterleaks is available in the devenv shell and through the mise Linux profile. To scan the history of a Git checkout, run this from its root:

```sh
betterleaks git --redact .
```

## Change your dotfiles

- **Edit a symlinked config.** Change its file under `dots/`, such as [Starship’s config](dots/starship/starship.toml). The installed link already points there. Reload the app if needed, then review the change with `git diff`.
- **Add a file to a managed app/tool.** Put it in the app’s directory under `dots/` and run `mise dot apply`. Entries using `symlink-each` link the included files individually, so other local files can coexist.
- **Add a new app/tool.** For example, put its settings in `dots/myapp/config.toml`, then add the following line under `[dotfiles]` in [the shared profile](dots/mise/config.toml) and run `mise dot apply`. This installs the file at `$XDG_CONFIG_HOME/myapp/config.toml` (normally `~/.config/myapp/config.toml`).

  ```toml
  "myapp" = { mode = "symlink-each", variants = [{ default = true, target = "{{ xdg_config_home }}/myapp" }] }
  ```

- **Remove a file or app.** Delete its source under `dots/`. Remove its profile entry if you’re retiring the whole app or an explicitly mapped file. On each machine, use `mise dot apply --prune --dry-run` to preview cleanup of orphaned files managed by mise, then run `mise dot apply --prune` if the preview matches what you want to remove. To keep a local copy, copy the contents before deleting the source, then replace the link with that copy.

### Share changes

Commit the changed files and profile entries, then push. On an already configured machine, pull and apply from its checkout.

```sh
git pull --ff-only
mise dot apply
mise dot status
```

On Linux, apply newly declared system packages and tools together with `mise bootstrap --only packages,tools`. The tools phase also builds Bat’s theme cache.

**Codex is a one-time template.** Mise creates the file only if it is missing. Existing configurations stay unchanged, even if they lack a status line. Edit `~/.codex/config.toml` (or `$CODEX_HOME/config.toml`) for the current machine. Edit [the template](dots/codex/config.toml.tera) to change defaults for new installations.

### Claude Code status line

`mise dot apply` links [the status-line script](dots/.claude/statusline-command.sh) into `~/.claude/` and merges [the statusLine entry](dots/.claude/settings.json) into `~/.claude/settings.json`, preserving other settings. Start a new Claude Code session to see it.

The first row shows the model, effort, Git branch or detached commit, and current directory. The second shows a context bar, 5-hour and 7-day usage, and the session ID. The bar is green below 30%, yellow at 30–39%, and red from 40%. Effort and usage appear when Claude Code supplies them. The script requires Bash and jq, which the Linux profile already provides or installs. [Claude Code status line documentation](https://code.claude.com/docs/en/statusline)

## Manage packages and profiles

| Task | Where or how |
| --- | --- |
| Install newly configured tools or required versions | `mise install` |
| Upgrade mise-managed tools within configured version constraints | `mise up` |
| Apply system package declarations | `mise bootstrap packages apply` |
| Change NixOS settings | Put OS-specific dotfiles in [the NixOS profile](dots/mise/config.nixos.toml). Manage packages and runtimes in your NixOS system configuration. |
| Override settings on one machine | Use `config.local.toml` or `miserc.local.toml` under `$XDG_CONFIG_HOME/mise` (normally `~/.config/mise`). |
| Check which profile loaded | Run `mise config ls`. [Profile selection](dots/mise/miserc.toml) automatically selects `nixos` on NixOS and `linux` on other Linux distributions. To select one explicitly, use `MISE_ENV` or run a command such as `mise -E linux config ls`. |

In the [Linux profile](dots/mise/config.linux.toml), add mise-managed tools under `[tools]` and system packages under `[bootstrap.packages]`. The profile declares `apt:` packages for Debian and Ubuntu and `dnf:` packages for Fedora. Mise skips entries whose package manager is unavailable. For example, declare Vim as follows and run `mise bootstrap packages apply`.

```toml
[bootstrap.packages]
"apt:vim" = "latest"
"dnf:vim-enhanced" = "latest"
```

If you previously selected `ubuntu` explicitly, switch to `linux`. Run `mise dot apply` to link the new profile. To preview cleanup of the old managed link, run `mise dot apply --prune --dry-run`.

For a shell config whose contents vary by OS, set its dotfile entry to `mode = "template"` and check the active profile in the Tera source.

```jinja
{% if mise_env is defined and "linux" in mise_env %}
alias update-tools="mise up"
{% endif %}
```

## Update from any directory

Run `update` or its shell alias `up`. On NixOS, the command refreshes `flake.lock` in `~/repos/github/pszponder/nixconfig` and then asks before rebuilding and activating the configuration named after the local hostname. If you decline, the lock file stays updated.

On other systems, `update` runs [Topgrade](https://github.com/topgrade-rs/topgrade) and forwards any arguments. The mise Linux profile installs Topgrade. On other platforms, install Topgrade and put it on your `PATH`. Run `update --dry-run` to preview the upgrades Topgrade would run.

To deploy a new command, add it as an executable under `dots/bin/` and run `mise dot apply`. Mise links each file into `~/.local/bin/`.

## Nerd Fonts

Bootstrap installs Caskaydia Code, Caskaydia Mono, JetBrains Mono, and Symbols Only for the current user on non-NixOS Linux. Each run checks the [latest stable Nerd Fonts release](https://github.com/ryanoasis/nerd-fonts/releases/latest). It verifies the archive checksums and installs each new release in its own directory under `${XDG_DATA_HOME:-$HOME/.local/share}/fonts`.

To install the fonts separately from a checkout, run `mise run --skip-tools bootstrap-fonts`. The installer uses Bash, curl, GNU coreutils, jq, tar, and xz. It refreshes the font cache when `fc-cache` is available. On apt-based Linux, `mise bootstrap packages apply` installs curl, xz, and fontconfig. On Fedora, bootstrap installs xz and fontconfig and uses the system’s curl or curl-minimal. Run `mise install jq` to install jq separately.

## Optional setup

- **Bootstrap preview.** From a checkout, run:

  ```sh
  ./bootstrap.sh --dry-run
  ```

- **[Home directories](docs/home-directory-structure.md).** Bootstrap creates `~/repos/github`, `~/resources`, and `~/scratch`. To recreate just those directories, run `mise run bootstrap-dirs` from the checkout.
- **Git and SSH.** To generate missing keys separately, run `mise run bootstrap-ssh` from the checkout. Register `~/.ssh/github/pszponder/personal.pub` with GitHub. The managed Git config automatically selects that key for repos under `~/repos/github/pszponder/`. Run `mise run remote-ssh` to switch this checkout’s origin to SSH once SSH authentication is configured for it. Existing `~/.gitconfig` settings can override the managed Git config. [SSH client setup](docs/ssh-setup.md) · [Git with multiple SSH keys](docs/git-ssh-setup.md)

  The helper skips existing keys. For a server connection, select the default key with `ssh -i ~/.ssh/default user@host`. To verify GitHub setup from a repo under `~/repos/github/pszponder/`, use these checks.

  ```sh
  git config --show-origin --get core.sshCommand
  ssh -T -i ~/.ssh/github/pszponder/personal -o IdentitiesOnly=yes git@github.com
  ```

- **Shell and editor.** Open a new Bash, Zsh, or Fish session to load vi bindings and integrations for mise, Starship, Atuin, and zoxide when those commands are available. The shell sets `NVIM_APPNAME=nvim-lazyvim`. LazyVim downloads plugins on first launch.
- **Vim.** Mise links files from `dots/vim/` into `~/.vim/`. Vim checks `~/.vimrc` first, then [`~/.vim/vimrc`](dots/vim/vimrc). The repo config sets four-space indentation, smart-case search, and line numbers. Press Esc twice to clear search highlighting. LazyVim stays the default editor.
- **Tmux and Herdr.** See the [keybinding guide](docs/multiplexer-bindings.md) for pane, window, and session shortcuts.
- **Container shells.** Run `dsh` to pick a running Podman or Docker container with fzf. Canceling or finding no containers opens a new local shell. Run `exit` to return to the previous shell.
- **Bat.** The Linux profile installs Bat through mise. Bootstrap builds the theme cache after installation. On any profile, `mise dot apply` rebuilds the cache when the theme is present and `bat` or `batcat` is available. Run it after editing the theme.

## Running on Nix

With Nix and devenv installed, run this from the checkout:

```sh
devenv shell
```

The shell loads the tools declared in [`devenv.nix`](devenv.nix) using the inputs pinned in [`devenv.lock`](devenv.lock) and installs the repo’s Git hooks, including both Betterleaks checks. Those checks use the Betterleaks binary supplied by Nix.

Install mise on the host to run setup tasks from this shell. Use `mise tasks ls` to list them, `mise bootstrap` to set up the machine, and `mise dot apply` to refresh dotfile links. On NixOS, the [NixOS profile](dots/mise/config.nixos.toml) loads automatically and system packages stay managed by your NixOS configuration.

## References

- [mise documentation](https://mise.jdx.dev/) covers bootstrap, dotfile management, tools, and tasks.
- [devenv documentation](https://devenv.sh/) covers Nix-backed shells, Git hooks, and project tasks.
