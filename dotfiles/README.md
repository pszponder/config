# Dotfiles

## Set up a machine

For a fresh setup, run the installer in a terminal.

```sh
curl -fsSL https://raw.githubusercontent.com/pszponder/config/main/dotfiles/install.sh | bash
```

The installer clones or reuses `~/repos/github/pszponder/config` and runs `dotfiles/bootstrap.sh`. In an existing checkout, run `cd dotfiles` and then `./bootstrap.sh --dry-run` to preview setup. Run the commands below from `dotfiles/` unless indicated otherwise.

From the repository root, use `just dots bootstrap --dry-run` to preview and `just dots bootstrap` to run the installer from this checkout. To repeat one step, append `dirs`, `ssh`, or `nerdfonts` to `just dots bootstrap`.

Bootstrap offers to install mise if needed, including during a preview. On NixOS, you can install mise through your system configuration. On a normal run, bootstrap asks before backing up conflicting mise, Bash, or Zsh configs. It applies the dotfiles, creates the standard [home directories](docs/home-directory-structure.md), installs the active profile’s packages and tools, and prompts for passphrases for missing SSH keys. It installs Nerd Fonts on non-NixOS Linux workstations.

Open a new Bash, Zsh, or Fish session to load the shell configuration. For Git over SSH, follow the [GitHub key setup](docs/machine-configuration.md#git-and-ssh).

## Choose a profile

New machines default to CLI only. Bootstrap selects the package source separately, so Ubuntu Desktop and Ubuntu Server both use the Linux profile. From `dotfiles/`, choose one command. Append `--dry-run` to preview without saving a choice.

| Machine | Command |
| --- | --- |
| Ubuntu Server or other CLI-only host | `./bootstrap.sh --role server` |
| Ubuntu Desktop or other graphical workstation | `./bootstrap.sh --role workstation` |
| Workstation running Noctalia and Umbriel | `./bootstrap.sh --role workstation --desktop noctalia` |
| Existing Omarchy installation | `./bootstrap.sh --role workstation --desktop omarchy` |

[Catppuccin Mocha](docs/machine-configuration.md#colors) is the default for shared tools.

The same flags work with the installer using `bash -s -- --role workstation` at the end of the pipeline. The desktop layers deploy configuration files. Install the desktop applications separately on non-NixOS systems.

On our NixOS workstations, rebuild with the updated modules before running `./bootstrap.sh` without flags to pick up the system defaults. To refresh only the dotfiles on an existing workstation, run `./bootstrap.sh --only dotfiles`. See [profile selection and migration](docs/mise-configuration.md#machine-roles) for overrides and cleanup.

## Cheat sheet

After bootstrap, the global mise config is available from any directory. Run the commands from the checkout when working on this repo.

| Action | Command | Notes |
| --- | --- | --- |
| Verify the active global config | `mise config` | Look for `config.linux.toml` on Debian, Ubuntu, or Fedora, or `config.nixos.toml` on NixOS. |
| Install newly configured tools | `mise install` | Installs missing tools and versions from the loaded config. |
| Upgrade mise-managed tools | `mise up` | Alias for `mise upgrade`. Respects configured version constraints. |
| Preview dotfile changes | `mise dot diff` | Shows what applying dotfiles would change at their destinations. |
| Apply dotfiles | `mise dot apply` | Deploys symlinks, copies, and rendered templates. Run from the trusted checkout to restore missing global mise config links. |
| Check for drift or conflicts | `mise dot status` | Shows the state of managed dotfiles. |
| Apply declared system packages | `mise bootstrap packages apply` | Applies all `[bootstrap.packages]` entries supported by the host, including Fish. Add system packages in [config.linux.toml](dots/mise/config.linux.toml). On NixOS, use `nixos-rebuild`. |
| Update the machine | `update` or `up` | Uses Topgrade or the NixOS update workflow. See [system updates](docs/machine-configuration.md#system-updates). |
| List repo tasks | `mise tasks ls` | Run from the checkout. |

See the [mise CLI reference](https://mise.jdx.dev/cli/) for command options.

## Edit and sync dotfiles

Edit files under `dots/` and review your changes with `git diff`. Edits to symlinked files are picked up when the app reloads. Use `mise dot diff` and `mise dot apply` when adding files or changing how they deploy. See [managing dotfiles](docs/mise-configuration.md#managing-dotfiles) for adding configs, deploying commands, and pruning removed files.

Commit and push your changes. On another configured machine, run the following from its checkout.

```sh
git pull --ff-only
mise dot apply
mise dot status
```

On Linux outside NixOS, run `mise bootstrap --only packages,tools` to install newly declared system packages and tools together.

## Development setup

On non-NixOS hosts, the full bootstrap installs Nix with flakes enabled and installs [devenv](https://devenv.sh/) in your Nix profile if needed. It loads the repository's development environment to install the Git hooks and allows this checkout to auto-activate in shells configured with the devenv hook. Open a new login session after a fresh Nix installation so your shell picks up the Nix profile. To run just the development environment setup from `dotfiles/`, use `bash scripts/bootstrap-devenv.sh`.

On NixOS, run `devenv shell` from the repository root to load the development tools and install the Git hooks. See [Git hooks](../docs/git-hooks.md) for standalone setup and manual scans.

## Configuration guides

- [Mise profiles, packages, and dotfiles](docs/mise-configuration.md)
- [Changing default apps](docs/default-apps.md)
- [Shell, tools, updates, fonts, and SSH](docs/machine-configuration.md)
- [Codex and Claude Code](docs/coding-agents.md)
- [Tmux and Herdr keybindings](docs/multiplexer-bindings.md)
