# Dotfiles

Set up shell tools and optional desktop settings on Linux. Run as your regular user with Bash, Git and curl. On non-NixOS systems, install desktop applications separately.

## Install from GitHub

Review the [installer](install.sh), then run it from an interactive terminal as your regular user. It clones the repository into `~/repos/github/pszponder/config` if needed and starts dotfiles setup.

```sh
curl -fsSL https://raw.githubusercontent.com/pszponder/config/main/dotfiles/install.sh | bash
```

With no flags, setup uses your saved profile or system defaults. With neither, it applies the CLI-only profile. On a fresh Omarchy desktop, select the Omarchy profile explicitly:

```sh
curl -fsSL https://raw.githubusercontent.com/pszponder/config/main/dotfiles/install.sh |
  bash -s -- --role workstation --desktop omarchy
```

Append `--dry-run` to the Omarchy command to preview, or `--only dotfiles` to skip package and tool installation. For the no-flags example, replace `bash` with `bash -s -- --dry-run` to preview. Setup can prompt to install Mise in either mode.

## Preview from an existing checkout

From an [existing checkout](../README.md#get-the-repository), review the configuration before trusting it. Even a preview can install mise with your consent.

```sh
cd ~/repos/github/pszponder/config/dotfiles
if command -v mise >/dev/null; then mise trust; fi
./bootstrap.sh --dry-run
```

## Choose a profile

Run **one** command from `dotfiles/`. Append `--dry-run` to preview a specific choice before saving it.

| Machine | Command |
| --- | --- |
| Use saved or NixOS defaults, otherwise CLI only | `./bootstrap.sh` |
| CLI only | `./bootstrap.sh --role server` |
| Graphical workstation | `./bootstrap.sh --role workstation` |
| Noctalia and Umbriel | `./bootstrap.sh --role workstation --desktop noctalia` |
| Existing Omarchy desktop | `./bootstrap.sh --role workstation --desktop omarchy` |

Full setup installs tools, creates directories and sets up SSH keys. Review backup prompts and set passphrases for any new SSH keys. The [repository development environment](../docs/development.md) is a separate step. Open a new shell, then check the installed files.

```sh
mise dot status
```

## Next steps

- [Manage profiles, sync files or recover from conflicts](docs/mise-configuration.md)
- [Set up GitHub SSH](docs/machine-configuration.md#git-and-ssh) · [Shell tools and fonts](docs/machine-configuration.md) · [Colour themes](docs/theming.md)
- [Default apps](docs/default-apps.md) · [Desktop shortcuts](docs/umbriel-keybindings.md) · [Multiplexer bindings](docs/multiplexer-bindings.md)
- [Coding agents](docs/coding-agents.md) · [Home directories](docs/home-directory-structure.md)
