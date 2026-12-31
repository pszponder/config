# Workstation configuration

This repository manages Piotr’s Linux dotfiles with mise and NixOS systems with a shared flake.

## Start here

| Goal | Guide |
| --- | --- |
| Set up a new Omarchy workstation | [Omarchy quickstart](dotfiles/README.md#omarchy-quickstart) |
| Set up a shell or desktop on an existing system | [Install dotfiles](dotfiles/README.md#install-from-github) |
| Install NixOS from USB | Follow the [USB guide](nixconfig/docs/install.md) through `bash setup.sh install` as root |
| Install a remote host | Follow the [remote guide](nixconfig/docs/install-remote.md) |
| Finish first boot | Run `bash setup.sh dots` as the regular user after [first boot](nixconfig/docs/first-boot.md) |
| Update user files | Run `just dots diff`, then `just dots apply` |
| Update NixOS | Run `just nix preview`, then `just nix switch` using the [maintenance guide](nixconfig/docs/maintenance.md) |
| Change the configuration and run checks | [Development](docs/development.md) · [Testing](docs/testing.md) |

**Installing NixOS erases the selected disk.** Use the dotfiles guide if you only want user settings.

## Get the repository

Use the standard checkout path for automatic Git identity selection. If the installer already created it, skip the clone.

```sh
git clone https://github.com/pszponder/config.git ~/repos/github/pszponder/config
```

### Git quickstart

Omarchy workstation setup configures SSH and hooks for this checkout. To run those steps manually, use the checkout root:

- If you have a GitHub SSH key configured, run `just remote-ssh` to switch this checkout’s `origin` from HTTPS to SSH.
- Run `devenv shell` to install the Git hooks. If devenv is unavailable, run `just setup-git-hooks`. See [Git hooks](docs/git-hooks.md) for details.

## Secure a Linux server

Before applying the server profile, optionally run `bash setup.sh harden piotr@server --dry-run` from your workstation. Read the [provisioning and recovery guide](docs/server-hardening.md) before applying changes.

## Set up dotfiles

On a fresh Omarchy installation, run `omarchy update` before previewing or applying dotfiles. The Omarchy profile requires a version of mise that supports `mise bootstrap --prune-dotfiles`. See the [Omarchy quickstart](dotfiles/README.md#omarchy-quickstart).

Use `bash setup.sh dots` as your regular user to set up dotfiles on an installed system, including Omarchy. From the checkout root, preview a [dotfile profile](dotfiles/README.md#choose-a-profile) with mise installed. Review [mise.toml](dotfiles/mise.toml) before granting trust.

```sh
mise -C dotfiles trust
bash setup.sh dots --role workstation --desktop omarchy --dry-run
```

Drop `--dry-run` to apply. Add `--only dotfiles` to limit bootstrap to managed files and skip package and tool installation.

On Linux outside NixOS, full bootstrap installs Nix and devenv if missing and configures the repository's development shell and Git hooks.

Workstation setup installs Just. Open a new shell to list the available commands.

```sh
cd ~/repos/github/pszponder/config
just
```

## Ubuntu lab

Run from the checkout as your regular user on Ubuntu. Setup checks for `ID=ubuntu` in `/etc/os-release` before using sudo. The preview prints the planned commands without running them.

```sh
bash setup.sh lab --dry-run
bash setup.sh lab
```

Setup updates the APT package index, installs Git, clones `haccer/hacking-lab` into `hacking-lab` under the checkout, and runs its `setup.sh`. Once that succeeds, setup applies the workstation dotfiles with `--desktop none --only dotfiles`.

## Inspect and maintain a machine

Run these commands from the checkout root.

| Command | Purpose |
| --- | --- |
| `just info` | Show the host, checkout, profile and tool versions |
| `just doctor` | Check installed links, prerequisites, mise trust and executable Git hooks |
| `just dots profile` | Explain which profile setup selects and why |
| `just dots backups` | List setup and mise backup directories for manual review |
| `just dots update` | Upgrade mise tools within configured version constraints |
| `just nix hosts` | List host templates and configured hosts |
| `just nix status` | Compare active and booted systems, inspect the system profile and list failed services |
| `just nix rollback` | Confirm a switch to the previous persistent generation after checking `just nix history` |

Keep secrets outside the checkout. Nix can copy tracked files into the store.
