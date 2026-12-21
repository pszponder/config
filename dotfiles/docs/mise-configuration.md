# Mise configuration

## Profiles and packages

| Task | Where or how |
| --- | --- |
| Change NixOS settings | Put OS-specific dotfiles in [the NixOS profile](../dots/mise/config.nixos.toml). Manage packages and runtimes in your NixOS system configuration. |
| Override settings on one machine | Use `config.local.toml` or `miserc.local.toml` under `$XDG_CONFIG_HOME/mise` (normally `~/.config/mise`). |
| Check which profile loaded | Run `mise config ls`. [Profile selection](../dots/mise/miserc.toml) automatically selects `nixos` on NixOS and `linux` on other Linux distributions. To select one explicitly, use `MISE_ENV` or run a command such as `mise -E linux config ls`. |

In the [Linux profile](../dots/mise/config.linux.toml), add mise-managed tools under `[tools]` and system packages under `[bootstrap.packages]`. The profile declares `apt:` packages for Debian and Ubuntu and `dnf:` packages for Fedora. Mise skips entries whose package manager is unavailable. For example, declare Vim as follows and run `mise bootstrap packages apply`.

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

## Machine roles

[miserc.toml](../dots/mise/miserc.toml) selects the package source and adds the following layers.

- [Shared](../dots/mise/config.toml) covers the CLI, including shell configuration and terminal tools. This is the server configuration.
- [Workstation](../dots/mise/config.workstation.toml) adds Ghostty, VS Code, application defaults and graphical launchers.
- [Noctalia](../dots/mise/config.noctalia.toml) adds Umbriel bindings, Luciole, GTK bookmarks, wallpapers and the shell templates.
- Omarchy uses the shared CLI tools. It skips the generic workstation layer so the installed desktop can manage Bash, Ghostty, btop, VS Code, launchers and session startup.

[Bootstrap flags](../README.md#choose-a-profile) override system defaults and persist a marker named `server`, `workstation`, `omarchy` or `noctalia` under `$XDG_CONFIG_HOME/dotfiles` (normally `~/.config/dotfiles`). Remove the selected marker to follow the system again. NixOS workstation and Noctalia modules provide defaults under `/etc/dotfiles`. An SSH login uses the same settings as a local session.

Check `mise config ls` after setup. To change roles without reinstalling packages, pass the new role to bootstrap with `--only dotfiles`. Preview explicit profile changes with `--dry-run`. Bootstrap prunes inactive dotfile groups and removes known obsolete links that still point into this checkout. Back up edited settings first.

Run `bash tests/profiles.sh` from `dotfiles/` to exercise the profile resolver in temporary homes with simulated platform markers.

## Managing dotfiles

- **Edit a symlinked config.** Change its file under `dots/`, such as [Starship’s config](../dots/starship/starship.toml). The installed link already points there. Reload the app if needed, then review the change with `git diff`.
- **Add a file to a managed app/tool.** Put it in the app’s directory under `dots/` and run `mise dot apply`. Entries using `symlink-each` link the included files individually, so other local files can coexist.
- **Add a new app/tool.** For example, put its settings in `dots/myapp/config.toml`, then add the following line under `[dotfiles]` in [the shared profile](../dots/mise/config.toml) and run `mise dot apply`. This installs the file at `$XDG_CONFIG_HOME/myapp/config.toml` (normally `~/.config/myapp/config.toml`).

  ```toml
  "myapp" = { mode = "symlink-each", variants = [{ default = true, target = "{{ xdg_config_home }}/myapp" }] }
  ```

- **Remove a file or app.** Delete its source under `dots/`. Remove its profile entry if you’re retiring the whole app or an explicitly mapped file. On each machine, use `mise dot apply --prune --dry-run` to preview cleanup of orphaned files managed by mise, then run `mise dot apply --prune` if the preview matches what you want to remove. To keep a local copy, copy the contents before deleting the source, then replace the link with that copy.

To deploy a new command, add it as an executable under `dots/bin/` and run `mise dot apply`. Mise links each file into `~/.local/bin/`.

Edit [Umbriel's config](../dots/umbriel/config.toml) for global shortcuts and compositor settings, and [Noctalia's config](../dots/noctalia/config.toml) for shared shell preferences. Mise deploys both under `$XDG_CONFIG_HOME`. Umbriel selects the user config before system defaults at session startup. Noctalia's Settings UI saves per-machine overrides under `$XDG_STATE_HOME/noctalia/settings.toml`, which take precedence over the shared shell preferences.

See [Umbriel and Noctalia keybindings](umbriel-keybindings.md) for everyday shortcuts and examples of working with columns and tabs.

## How layers combine

The base configuration always loads. NixOS selects `nixos`, other Linux systems select `linux`. The following layers are additional.

| Selected profile     | repo-shell | workstation | noctalia |
| -------------------- | ---------- | ----------- | -------- |
| No marker or server  | yes        | no          | no       |
| Generic workstation  | yes        | yes         | no       |
| Noctalia workstation | yes        | yes         | yes      |
| Omarchy workstation  | no         | no          | no       |

Omarchy retains its own Bash, btop and desktop settings. For a single run, an explicit role and desktop set `DOTFILES_PROFILE`. Otherwise [miserc.toml](../dots/mise/miserc.toml) checks that variable, then local markers in order of server, workstation, Omarchy and Noctalia, then system defaults for Noctalia and workstation. Only an explicit profile selection through bootstrap persists a new marker.

## Preview and recovery

1. From a trusted dotfiles checkout, run `./bootstrap.sh --role server --dry-run --only dotfiles` or substitute the intended workstation flags. A missing mise can still trigger an installation prompt. Preview reports CLI conflicts and obsolete links. It skips the shell and mise backup steps.
2. On apply, bootstrap checks marker paths, handles conflicting mise files, locates mise and checks CLI and shell files. Review the proposed backup paths before consenting. It installs the global mise links first so subsequent tasks resolve the selected layers.
3. An explicit profile change asks mise to prune retired entries. Bootstrap also checks individual old links against the repository before unlinking them. It records the new marker after bootstrap succeeds.
4. If setup stops, inspect `mise dot status` and the printed backup directories. Compare saved originals with the destination before restoring any file. A failed run can leave changed links even when the previous marker remains. Resolve conflicts and repeat the same preview before retrying.
