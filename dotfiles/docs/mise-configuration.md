# Manage dotfiles with mise

Run Just and setup commands from the repository root. For direct mise diagnostics, work in the trusted `dotfiles/` directory.

```sh
cd ~/repos/github/pszponder/config/dotfiles
mise config ls
mise dot status
```

## Machine roles

[Choose a profile](../README.md#choose-a-profile) during bootstrap. The same selection applies locally and over SSH.

- [Shared](../dots/mise/config.toml) supplies shell configuration and CLI tools.
- [Workstation](../dots/mise/config.workstation.toml) adds Ghostty and prepares the VS Code user directory. Its `default-apps` entries add default apps, `environment.d` and launchers.
- [Noctalia](../dots/mise/config.noctalia.toml) adds Umbriel, Luciole and GTK bookmarks. Wallpapers come with the [colour themes](theming.md).
- [Omarchy](../dots/mise/config.omarchy.toml) takes the shared and workstation apps, including Bash, btop and Ghostty. It adds the hook that passes Omarchy's theme switches to the [theme command](theming.md#omarchy). Omarchy keeps its desktop, session environment and default-app lists, and the [bashrc](../dots/bash/bashrc) loads Omarchy's environment bootstrap.

## How layers combine

The base configuration always loads. [miserc.toml](../dots/mise/miserc.toml) selects the OS independently of the role.

| Selected role         | workstation | default-apps | noctalia | omarchy |
| --------------------- | ----------- | ------------ | -------- | ------- |
| Server or no defaults | no          | no           | no       | no      |
| Generic workstation   | yes         | yes          | no       | no      |
| Noctalia workstation  | yes         | yes          | yes      | no      |
| Omarchy workstation   | yes         | no           | no       | yes     |

The first match wins.

1. Explicit bootstrap flags set `DOTFILES_PROFILE` for the run. Otherwise mise uses the existing variable if set.
2. Local markers in `${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles` take precedence in this order — `server`, `workstation`, `omarchy`, `noctalia`.
3. System markers in `/etc/dotfiles` select Noctalia before workstation.
4. Without a match, only CLI settings apply.

Bootstrap saves an explicit selection after success. Remove the local marker to follow system defaults again.

## Profiles and packages

On NixOS, manage packages in [NixOS modules](../../nixconfig/docs/architecture.md). Reserve [config.nixos.toml](../dots/mise/config.nixos.toml) for OS-specific user files.

On other Linux systems, edit [config.linux.toml](../dots/mise/config.linux.toml). Use `[tools]` for mise tools and `[bootstrap.packages]` for system packages. Mise skips unavailable package managers.

```toml
[bootstrap.packages]
"apt:vim" = "latest"
"dnf:vim-enhanced" = "latest"
```

Install newly declared packages and tools together.

```sh
mise bootstrap --only packages,tools
```

| Task                               | Command                         |
| ---------------------------------- | ------------------------------- |
| Install declared tools             | `mise install`                  |
| Upgrade within version constraints | `mise up`                       |
| Install only system packages       | `mise bootstrap packages apply` |
| List dotfile recipes from the root | `just --list dots`              |
| Inspect the Linux layer explicitly | `mise -E linux config ls`       |

Use `config.local.toml` or `miserc.local.toml` under `~/.config/mise` for machine-specific overrides. If you set `MISE_ENV=ubuntu`, switch to `linux`.

## Managing dotfiles

| Change | Action |
| --- | --- |
| Edit a symlink | Edit the source under `dots/` and reload the app. |
| Edit a writable template | Edit the source, preview the diff and apply. |
| Add a command | Make the file executable under `dots/bin/` and apply to link it into `~/.local/bin/`. |
| Add a file to a managed directory | For `symlink-each`, add the file and apply. Other local files can coexist. |

For a new app, put its files in `dots/myapp/` and add this entry to the existing `[dotfiles]` table in the [shared profile](../dots/mise/config.toml).

```toml
"myapp" = { mode = "symlink-each", variants = [
  { default = true, target = "{{ xdg_config_home }}/myapp" },
] }
```

For OS-specific content, use `mode = "template"` and check the active layer in the Tera source.

```jinja
{% if mise_env is defined and "linux" in mise_env %}
alias update-tools="mise up"
{% endif %}
```

### From the repository root

Run `just dots profile` to see the selected role, desktop and source. If the source is `DOTFILES_PROFILE`, that environment variable overrides the saved marker for this shell. Run `just dots` for the full command list.

| Task                                     | Command                        |
| ---------------------------------------- | ------------------------------ |
| Preview bootstrap                        | `bash setup.sh dots --dry-run` |
| Run full setup                           | `bash setup.sh dots`           |
| Review managed files                     | `just dots status`             |
| Preview changes                          | `just dots diff`               |
| Apply reviewed changes                   | `just dots apply`              |
| Upgrade tools within configured versions | `just dots update`             |
| List backup directories                  | `just dots backups`            |

### Sync another machine

On Omarchy, **Update → Omarchy** runs the [post-update hook](../dots/omarchy/hooks/post-update.d/50-dotfiles) after system updates. It pulls the checkout's configured upstream with `git pull --ff-only`, applies dotfiles with `mise dot apply --yes`, and upgrades mise tools with `mise up`. If the pull fails, the hook stops before running mise. If you already bootstrapped the Omarchy profile, run `just dots apply` once from the updated checkout to install the hook.

After pushing changes, run these commands from the repository root on the other machine. Symlinked files change as soon as Git updates the checkout.

```sh
git pull --ff-only
just dots diff
```

Back up local edits before applying.

```sh
just dots apply
just dots status
```

### Lazydocker

On Omarchy, bootstrap installs Lazydocker through pacman so the Docker shortcut can find it in `/usr/bin`. From the repository root, run `bash setup.sh dots --only packages` to link the current mise profiles and apply the package declarations. To install just the system package, run `sudo pacman -S lazydocker`. Other systems using the Linux profile can run `mise install lazydocker`. Run `just dots apply` from the repository root to link the Podman launcher.

Run `lazydocker` (or `ld`) for your usual Docker connection. Run `lazydocker-podman` for rootless Podman on Linux. The launcher starts the systemd user socket on demand and sets `DOCKER_HOST` for that invocation. Some Lazydocker actions still invoke Docker or Docker Compose commands and may need additional configuration with Podman. [Podman API service](https://docs.podman.io/en/stable/markdown/podman-system-service.1.html) · [Lazydocker Podman compatibility issue](https://github.com/jesseduffield/lazydocker/issues/556)

The Omarchy bootstrap runs Omarchy’s Sudoless Docker setup when the command is available. Confirm its prompt to grant your account root-equivalent access through the `docker` group. Reboot after bootstrap finishes to use **Super + Shift + D** without a password prompt. On an existing machine, run `omarchy-setup-security-sudoless-docker` to apply just this setting.

### Retire managed files

Save any local copy before deleting its source. Remove the profile mapping if you retire an entire app or explicitly mapped file. Preview cleanup on each machine.

```sh
just dots apply --prune --dry-run
```

Run `just dots apply --prune` only after checking the proposed removals.

### Desktop overrides

Edit [Umbriel](../dots/umbriel/config.toml) for [shortcuts](umbriel-keybindings.md) and [Noctalia](../dots/noctalia/config.toml) for shared shell preferences. Noctalia’s Settings UI writes local overrides to `$XDG_STATE_HOME/noctalia/settings.toml`. Those values take priority.

## Preview and recovery

From the repository root, preview a role change without installing packages. Substitute the [flags for your machine](../README.md#choose-a-profile).

```sh
bash setup.sh dots --role workstation --only dotfiles --dry-run
```

Preview requires mise and a trusted checkout. It shows CLI, Ghostty and shell conflicts, obsolete links, and the backups Mise plans for other managed files. Apply uses the same Mise conflict handling and stores those backups under Mise's state directory.

On apply, bootstrap checks marker paths and mise compatibility before offering backups. It collects all backup approvals before moving any files. It then links mise, applies the selected layers and prunes retired links on explicit profile changes.

On failure, bootstrap restores backups where the original path remains vacant and leaves other backups for manual review. If interrupted, run `just dots status` and `just dots backups`. The latter lists directories for shell, mise and application backups, including mise’s timestamped backups. It leaves the contents untouched. Links may have changed even if the previous marker remains. Compare the originals before restoring files, then repeat the preview.

For more options, see the [mise CLI reference](https://mise.jdx.dev/cli/).

## VS Code Settings Sync

Settings Sync owns personal settings, keybindings and extensions. The files under `dots/Code/User/` are reference copies. Bootstrap converts the old checkout keybindings link to a regular file once. It leaves existing local shortcuts alone.

On Omarchy the [pre-dotfiles hook](../scripts/vscode-local.sh) uses Python 3 to update only the package update mode, the GNOME Keyring backend and the Settings Sync exclusions for `update.mode` and `workbench.colorTheme`. It preserves comments, custom exclusions and VS Code’s generated crash reporter ID. Explicit negative exclusions are respected. The hook seeds a missing color theme from Omarchy unless editor theming is disabled. Omarchy handles later theme changes.

Run `bash dotfiles/scripts/vscode-local.sh` to reapply these local settings without refreshing the desktop. Restart VS Code after changing runtime arguments.
