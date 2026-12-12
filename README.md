# Dotfiles

Keep this checkout wherever you want your dotfiles to live. Most installed files are symlinks into `dots/`, so editing a file here also changes the config your app reads.

## Deploy on a machine

Back up any custom `~/.bashrc`, `~/.zshrc`, or Fish `config.fish` first. If migrating from Stow, unstow the old links and remove any obsolete `ZDOTDIR` override in `~/.zshenv`.

### From the Git URL

With mise installed, run these commands from your home directory. The first clones the repo and links its mise profiles. The second loads those profiles and applies your dotfiles, packages, and tools.

```sh
cd ~
mise bootstrap --from https://github.com/pszponder/dotfiles-mise.git
mise bootstrap
```

To update the same checkout later and apply its changes, run both commands from your home directory.

```sh
mise bootstrap --from https://github.com/pszponder/dotfiles-mise.git --update
mise bootstrap
```

### From a checkout

```sh
git clone https://github.com/pszponder/dotfiles-mise.git
cd dotfiles-mise
if command -v mise >/dev/null; then mise trust; fi
./bootstrap.sh --dry-run
./bootstrap.sh
```

Run setup in a terminal. Bootstrap creates `~/repos/github`, `~/resources`, and `~/scratch`, then prompts for passphrases for any missing SSH keys. Use `./bootstrap.sh --skip task` for unattended setup without key generation.

If mise is missing, the script asks to install it with `curl` (normally at `~/.local/bin/mise`), even for a preview. On NixOS you can install mise through your system configuration. The script offers to move conflicting mise configs, including an old directory symlink, to a sibling `mise.backup.*` directory.

To repair the global profile links and apply the linked configuration, run these commands from the trusted checkout.

```sh
mise dot apply
mise bootstrap
```

## Change your dotfiles

- **Edit an existing config.** Change its file under `dots/`, such as [Starship’s config](dots/starship/starship.toml). The installed link already points there. Reload the app if needed, then review the change with `git diff`.
- **Add a file to a managed app.** Put it in the app’s directory under `dots/` and run `mise dot apply`. Entries using `symlink-each` link the included files individually, so other local files can coexist.
- **Add a new app.** For example, put its settings in `dots/myapp/config.toml`, then add the following line under `[dotfiles]` in [the shared profile](dots/mise/config.toml) and run `mise dot apply`. This installs the file at `$XDG_CONFIG_HOME/myapp/config.toml` (normally `~/.config/myapp/config.toml`).

  ```toml
  "myapp" = { mode = "symlink-each", variants = [{ default = true, target = "{{ xdg_config_home }}/myapp" }] }
  ```

- **Remove a file or app.** Delete its source under `dots/`. Remove its profile entry if you’re retiring the whole app or an explicitly mapped file. On each machine, inspect the old installed path with `ls -l` and use `unlink` on any leftover symlink pointing to the retired source. To keep a local copy, copy the contents before deleting the source, then replace the link with that copy.
- **Share changes.** Commit the changed files and profile entries, then push. On another machine, run the following from its checkout to deploy and check the result.

  ```sh
  git pull --ff-only
  ./bootstrap.sh
  mise dot status
  ```

**Codex is a one-time template.** Edit `~/.codex/config.toml` (or `$CODEX_HOME/config.toml`) for the current machine. Edit [the template](dots/codex/config.toml.tera) to change defaults for new installations.

## Manage packages and profiles

| Task | Where or how |
| --- | --- |
| Apply dotfiles and install missing packages and tools | `mise bootstrap` |
| Also upgrade within configured version constraints | `mise bootstrap --upgrade` |
| Upgrade only mise-managed tools | `mise up` |
| Change NixOS settings | Put OS-specific dotfiles in [the NixOS profile](dots/mise/config.nixos.toml). Manage packages and runtimes in your NixOS system configuration. |
| Override settings on one machine | Use `config.local.toml` or `miserc.local.toml` under `$XDG_CONFIG_HOME/mise` (normally `~/.config/mise`). |
| Check which profile loaded | Run `mise config ls`. [Profile selection](dots/mise/miserc.toml) is automatic on Ubuntu and NixOS. To select one explicitly, use `MISE_ENV` or run a command such as `mise -E ubuntu config ls`. |

In the [Ubuntu profile](dots/mise/config.ubuntu.toml), add mise-managed tools under `[tools]` and system packages under `[bootstrap.packages]`. For example, to install curl on the next `mise bootstrap`, use this TOML entry.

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
- **Git and SSH.** To generate missing keys separately, run `mise run bootstrap-ssh` from the checkout. Register `~/.ssh/github/pszponder/personal.pub` with GitHub, then run `mise run remote-ssh` to switch this checkout’s origin to SSH. The personal key applies to repos under `~/repos/github/pszponder/`. Existing `~/.gitconfig` settings can override the managed Git config. [SSH client setup](docs/ssh-setup.md) · [Git with multiple SSH keys](docs/git-ssh-setup.md)

  The helper skips existing keys. For a server connection, select the default key with `ssh -i ~/.ssh/default user@host`. To verify GitHub setup from a repo under `~/repos/github/pszponder/`, use these checks.

  ```sh
  git config --show-origin --get core.sshCommand
  ssh -T -i ~/.ssh/github/pszponder/personal -o IdentitiesOnly=yes git@github.com
  ```

- **Shell and editor.** Open a new Bash, Zsh, or Fish session for vi bindings and the installed mise, Starship, Atuin, and zoxide integrations. The shell sets `NVIM_APPNAME=nvim-lazyvim`. LazyVim downloads plugins on first launch. After changing the bat theme, run `bat cache --build`.
- **Contributor tools.** Run `devenv shell` to load pinned tools and install Git hooks. It provides Taplo for `mise run bootstrap-codex-preferences`, which adds the status line to an existing Codex config if missing.
