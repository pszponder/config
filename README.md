# Dotfiles

## Deploy on a machine

### From the Git URL

With mise installed, start from your home directory. The first bootstrap clones the repo and deploys its mise profiles and dotfiles. Trust the checkout, then finish setup from inside it so mise can load the linked profiles and run the repo's SSH task.

```sh
mise bootstrap --from https://github.com/pszponder/dotfiles.git --skip task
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

Run setup in a terminal. Bootstrap creates `~/repos/github`, `~/resources`, and `~/scratch`, then prompts for passphrases for any missing SSH keys. To skip key generation, use `./bootstrap.sh --skip task`. For URL setup, add `--skip task` to the final `mise bootstrap` as well.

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

If the pull also changes configured tools or system packages, use the relevant command below.

If you are adding Bat to an existing Ubuntu setup, run `mise install bat` and then `mise dot apply` to build the theme cache.

**Codex is a one-time template.** Edit `~/.codex/config.toml` (or `$CODEX_HOME/config.toml`) for the current machine. Edit [the template](dots/codex/config.toml.tera) to change defaults for new installations.

## Manage packages and profiles

| Task                                                             | Where or how                                                                                                                                                                                     |
| ---------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Install newly configured tools or required versions              | `mise install`                                                                                                                                                                                   |
| Upgrade mise-managed tools within configured version constraints | `mise up`                                                                                                                                                                                        |
| Apply Ubuntu system package declarations                         | `mise bootstrap packages apply`                                                                                                                                                                  |
| Change NixOS settings                                            | Put OS-specific dotfiles in [the NixOS profile](dots/mise/config.nixos.toml). Manage packages and runtimes in your NixOS system configuration.                                                   |
| Override settings on one machine                                 | Use `config.local.toml` or `miserc.local.toml` under `$XDG_CONFIG_HOME/mise` (normally `~/.config/mise`).                                                                                        |
| Check which profile loaded                                       | Run `mise config ls`. [Profile selection](dots/mise/miserc.toml) is automatic on Ubuntu and NixOS. To select one explicitly, use `MISE_ENV` or run a command such as `mise -E ubuntu config ls`. |

In the [Ubuntu profile](dots/mise/config.ubuntu.toml), add mise-managed tools under `[tools]` and system packages under `[bootstrap.packages]`. For example, declare curl as follows and run `mise bootstrap packages apply`.

```toml
[bootstrap.packages]
"apt:curl" = "latest"
```

For a shell config whose contents vary by OS, set its dotfile entry to `mode = "template"` and check the active profile in the Tera source.

```jinja
{% if mise_env is defined and "ubuntu" in mise_env %}
alias update="sudo apt update && sudo apt upgrade"
{% endif %}
```

## Optional setup

- **Home directories.** Bootstrap creates `~/repos/github`, `~/resources`, and `~/scratch`. To recreate just those directories, run `mise run bootstrap-dirs` from the checkout.
- **Git and SSH.** To generate missing keys separately, run `mise run bootstrap-ssh` from the checkout. Register `~/.ssh/github/pszponder/personal.pub` with GitHub. The managed Git config automatically selects that key for repos under `~/repos/github/pszponder/`. Run `mise run remote-ssh` to switch this checkout’s origin to SSH once SSH authentication is configured for it. Existing `~/.gitconfig` settings can override the managed Git config. [SSH client setup](docs/ssh-setup.md) · [Git with multiple SSH keys](docs/git-ssh-setup.md)

  The helper skips existing keys. For a server connection, select the default key with `ssh -i ~/.ssh/default user@host`. To verify GitHub setup from a repo under `~/repos/github/pszponder/`, use these checks.

  ```sh
  git config --show-origin --get core.sshCommand
  ssh -T -i ~/.ssh/github/pszponder/personal -o IdentitiesOnly=yes git@github.com
  ```

- **Shell and editor.** Open a new Bash, Zsh, or Fish session to load vi bindings and integrations for mise, Starship, Atuin, and zoxide when those commands are available. The shell sets `NVIM_APPNAME=nvim-lazyvim`. LazyVim downloads plugins on first launch.
- **Bat.** The Ubuntu profile installs Bat through mise. Bootstrap builds the theme cache after installation. On any profile, `mise dot apply` rebuilds the cache when the theme is present and `bat` or `batcat` is available. Run it after editing the theme.
- **Contributor tools.** Run `devenv shell` to load pinned tools and install Git hooks. It provides Taplo for `mise run bootstrap-codex-preferences`, which adds the status line to an existing Codex config if missing.
