# Dotfiles

## Set up a machine

For a fresh setup, run the installer in a terminal.

```sh
curl -fsSL https://raw.githubusercontent.com/pszponder/dotfiles/main/install.sh | bash
```

The installer clones the repo into `~/repos/github/pszponder/dotfiles` and runs `bootstrap.sh`. If you already have a checkout, run `./bootstrap.sh` from it. Use `./bootstrap.sh --dry-run` from the checkout to preview bootstrap.

Bootstrap offers to install mise if needed, including during a preview. On NixOS, you can install mise through your system configuration. On a normal run, bootstrap asks before backing up conflicting mise, Bash, or Zsh configs. It applies the dotfiles, creates the standard [home directories](docs/home-directory-structure.md), installs the active profile’s packages and tools, and prompts for passphrases for missing SSH keys. It also installs Nerd Fonts on Linux outside NixOS.

Open a new Bash, Zsh, or Fish session to load the shell configuration. For Git over SSH, follow the [GitHub key setup](docs/machine-configuration.md#git-and-ssh).

## Cheat sheet

After bootstrap, the global mise config is available from any directory. Run the commands from the checkout when working on this repo.

| Action                          | Command                         | Notes                                                                                                                        |
| ------------------------------- | ------------------------------- | ---------------------------------------------------------------------------------------------------------------------------- |
| Verify the active global config | `mise config`                   | Look for `config.linux.toml` on Debian, Ubuntu, or Fedora, or `config.nixos.toml` on NixOS.                                  |
| Install newly configured tools  | `mise install`                  | Installs missing tools and versions from the loaded config.                                                                  |
| Upgrade mise-managed tools      | `mise up`                       | Alias for `mise upgrade`. Respects configured version constraints.                                                           |
| Preview dotfile changes         | `mise dot diff`                 | Shows what applying dotfiles would change at their destinations.                                                             |
| Apply dotfiles                  | `mise dot apply`                | Deploys symlinks, copies, and rendered templates. Run from the trusted checkout to restore missing global mise config links. |
| Check for drift or conflicts    | `mise dot status`               | Shows the state of managed dotfiles.                                                                                         |
| Apply declared system packages  | `mise bootstrap packages apply` | Applies all `[bootstrap.packages]` entries supported by the host, including Fish. Add system packages in [config.linux.toml](dots/mise/config.linux.toml). On NixOS, use `nixos-rebuild`. |
| Update the machine              | `update` or `up`                | Uses Topgrade or the NixOS update workflow. See [system updates](docs/machine-configuration.md#system-updates).              |
| List repo tasks                 | `mise tasks ls`                 | Run from the checkout.                                                                                                       |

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

With Nix and [devenv](https://devenv.sh/) installed, run `devenv shell` from the checkout to load the development tools and install the Git hooks. Install mise on the host to run bootstrap and dotfile tasks from this shell. For standalone hooks, run `mise run setup-git-hooks` from the checkout. See [Git hooks](docs/git-hooks.md) for prerequisites and manual scans.

## Configuration guides

- [Mise profiles, packages, and dotfiles](docs/mise-configuration.md)
- [Shell, tools, updates, fonts, and SSH](docs/machine-configuration.md)
- [Codex and Claude Code](docs/coding-agents.md)
- [Tmux and Herdr keybindings](docs/multiplexer-bindings.md)
