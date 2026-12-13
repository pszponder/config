# Dotfiles

## Deploy on a machine

### From the Git URL

With mise installed, start from your home directory. The first bootstrap clones the repo and deploys its mise profiles and dotfiles. Trust the checkout, then finish setup from inside it so mise can load the linked profiles and run the repo's SSH task.

```sh
mise bootstrap --from https://github.com/pszponder/dotfiles.git --skip task,final-hook
cd "${MISE_DATA_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/mise}/bootstrap-repo"
mise trust
mise bootstrap
```

For later updates, follow [Share changes](#share-changes) from the same checkout.

### From a checkout

```sh
mkdir -p "$HOME/repos/github/pszponder"
git clone https://github.com/pszponder/dotfiles.git "$HOME/repos/github/pszponder/dotfiles"
cd "$HOME/repos/github/pszponder/dotfiles"
if command -v mise >/dev/null; then mise trust; fi
./bootstrap.sh --dry-run
./bootstrap.sh
```

Run setup in a terminal. Bootstrap creates `~/repos/github`, `~/resources`, and `~/scratch`, installs the active profile’s packages and tools, then prompts for passphrases for any missing SSH keys. The final hook installs Nerd Fonts on non-NixOS Linux. To skip key generation, use `./bootstrap.sh --skip task`. For URL setup, add `--skip task` to the final `mise bootstrap` as well.

If mise is missing, the script asks to install it with `curl` (normally at `~/.local/bin/mise`), even for a preview. On NixOS you can install mise through your system configuration. The script offers to move conflicting mise configs, including an old directory symlink, to a sibling `mise.backup.*` directory.

To restore missing global profile links and apply dotfiles, run `mise dot apply` from the trusted checkout.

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

**Codex is a one-time template.** Edit `~/.codex/config.toml` (or `$CODEX_HOME/config.toml`) for the current machine. Edit [the template](dots/codex/config.toml.tera) to change defaults for new installations.

## Manage packages and profiles

| Task                                                             | Where or how                                                                                                                                                                                                                                   |
| ---------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Install newly configured tools or required versions              | `mise install`                                                                                                                                                                                                                                 |
| Upgrade mise-managed tools within configured version constraints | `mise up`                                                                                                                                                                                                                                      |
| Apply system package declarations                                | `mise bootstrap packages apply`                                                                                                                                                                                                                |
| Change NixOS settings                                            | Put OS-specific dotfiles in [the NixOS profile](dots/mise/config.nixos.toml). Manage packages and runtimes in your NixOS system configuration.                                                                                                 |
| Override settings on one machine                                 | Use `config.local.toml` or `miserc.local.toml` under `$XDG_CONFIG_HOME/mise` (normally `~/.config/mise`).                                                                                                                                      |
| Check which profile loaded                                       | Run `mise config ls`. [Profile selection](dots/mise/miserc.toml) automatically selects `nixos` on NixOS and `linux` on other Linux distributions. To select one explicitly, use `MISE_ENV` or run a command such as `mise -E linux config ls`. |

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
alias update="mise up"
{% endif %}
```

## Nerd Fonts

Bootstrap installs Caskaydia Code, Caskaydia Mono, JetBrains Mono, and Symbols Only for the current user on non-NixOS Linux. Each run checks the [latest stable Nerd Fonts release](https://github.com/ryanoasis/nerd-fonts/releases/latest). It verifies the archive checksums and installs each new release in its own directory under `${XDG_DATA_HOME:-$HOME/.local/share}/fonts`.

To install the fonts separately from a checkout, run `mise run --skip-tools bootstrap-fonts`. The installer uses Bash, curl, GNU coreutils, jq, tar, and xz. It refreshes the font cache when `fc-cache` is available. On apt-based Linux, `mise bootstrap packages apply` installs curl, xz, and fontconfig. On Fedora, bootstrap installs xz and fontconfig and uses the system’s curl or curl-minimal. Run `mise install jq` to install jq separately.

## Optional setup

- **Home directories.** Bootstrap creates `~/repos/github`, `~/resources`, and `~/scratch`. To recreate just those directories, run `mise run bootstrap-dirs` from the checkout.
- **Git and SSH.** To generate missing keys separately, run `mise run bootstrap-ssh` from the checkout. Register `~/.ssh/github/pszponder/personal.pub` with GitHub. The managed Git config automatically selects that key for repos under `~/repos/github/pszponder/`. Run `mise run remote-ssh` to switch this checkout’s origin to SSH once SSH authentication is configured for it. Existing `~/.gitconfig` settings can override the managed Git config. [SSH client setup](docs/ssh-setup.md) · [Git with multiple SSH keys](docs/git-ssh-setup.md)

  The helper skips existing keys. For a server connection, select the default key with `ssh -i ~/.ssh/default user@host`. To verify GitHub setup from a repo under `~/repos/github/pszponder/`, use these checks.

  ```sh
  git config --show-origin --get core.sshCommand
  ssh -T -i ~/.ssh/github/pszponder/personal -o IdentitiesOnly=yes git@github.com
  ```

- **Shell and editor.** Open a new Bash, Zsh, or Fish session to load vi bindings and integrations for mise, Starship, Atuin, and zoxide when those commands are available. The shell sets `NVIM_APPNAME=nvim-lazyvim`. LazyVim downloads plugins on first launch.
- **Bat.** The Linux profile installs Bat through mise. Bootstrap builds the theme cache after installation. On any profile, `mise dot apply` rebuilds the cache when the theme is present and `bat` or `batcat` is available. Run it after editing the theme.

## Betterleaks Git hooks

The Linux profile installs Betterleaks for manual scans. Run `betterleaks git --redact .` from a Git checkout to scan its history.

To enable automatic scans for this checkout without devenv, run `mise run setup-git-hooks`. If other mise tools are still missing, use `mise run --skip-tools setup-git-hooks` to install only Betterleaks. The task uses Betterleaks from your shell when available, or installs it through mise. It registers Git hooks that scan staged changes before a commit and history reachable from pushed refs before a push. It stops if either hook already exists or Git uses a custom `core.hooksPath`. To disable the standalone hooks, remove the `pre-commit` and `pre-push` symlinks created by the task from the directory reported at setup.

## Running on Nix

With Nix and devenv installed, run this from the checkout:

```sh
devenv shell
```

The shell loads the tools declared in [`devenv.nix`](devenv.nix) using the inputs pinned in [`devenv.lock`](devenv.lock) and installs the repo’s Git hooks, including both Betterleaks checks. Those checks use the Betterleaks binary supplied by Nix. It includes Taplo, which `mise run bootstrap-codex-preferences` uses to add a missing status line to an existing Codex config.

Install mise on the host to run setup tasks from this shell. Use `mise tasks ls` to list them, `mise bootstrap` to set up the machine, and `mise dot apply` to refresh dotfile links. On NixOS, the [NixOS profile](dots/mise/config.nixos.toml) loads automatically and system packages stay managed by your NixOS configuration.

## References

- [mise documentation](https://mise.jdx.dev/) covers bootstrap, dotfile management, tools, and tasks.
- [devenv documentation](https://devenv.sh/) covers Nix-backed shells, Git hooks, and project tasks.
