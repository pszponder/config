# Workstation configuration

This repository manages Piotr’s Linux dotfiles with mise and NixOS systems with a shared flake.

## Start here

| Goal | Guide |
| --- | --- |
| Set up a shell or desktop on an existing system | [Dotfiles](dotfiles/README.md) |
| Install NixOS or update a host | [NixOS](nixconfig/README.md) |
| Change the configuration and run checks | [Development](docs/development.md) · [Testing](docs/testing.md) |

**Installing NixOS erases the selected disk.** Use the dotfiles guide if you only want user settings.

## Get the repository

Use the standard checkout path for automatic Git identity selection. If the installer already created it, skip the clone.

```sh
git clone https://github.com/pszponder/config.git ~/repos/github/pszponder/config
```

From the checkout root, preview a [dotfile profile](dotfiles/README.md#choose-a-profile) after reviewing and trusting the mise configuration.

```sh
bash setup.sh dots --role workstation --desktop omarchy --dry-run
```

Workstation setup installs Just. Open a new shell to list the available commands.

```sh
cd ~/repos/github/pszponder/config
just
```

Keep secrets outside the checkout. Nix can copy tracked files into the store.
