# Workstation configuration

This repository manages Piotr’s Linux dotfiles with mise and NixOS systems with a shared flake.

## Start here

| Goal | Guide |
| --- | --- |
| Set up a shell or desktop on an existing system | [Install dotfiles](dotfiles/README.md#install-from-github) |
| Install NixOS or update a host | [NixOS](nixconfig/README.md) |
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

## Set up dotfiles

Use `bash setup.sh dots` as your regular user to set up dotfiles on an installed system, including Omarchy. From the checkout root, preview a [dotfile profile](dotfiles/README.md#choose-a-profile) after reviewing and trusting the mise configuration.

```sh
bash setup.sh dots --role workstation --desktop omarchy --dry-run
```

Drop `--dry-run` to apply. Add `--only dotfiles` to limit bootstrap to managed files and skip package and tool installation.

On Linux outside NixOS, full bootstrap installs Nix and devenv if missing and configures the repository's development shell and Git hooks.

Workstation setup installs Just. Open a new shell to list the available commands.

```sh
cd ~/repos/github/pszponder/config
just
```

Keep secrets outside the checkout. Nix can copy tracked files into the store.
