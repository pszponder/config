# Dotfiles

Set up shell tools and optional desktop settings on Linux. Run as your regular user with Bash, Git and curl. On non-NixOS systems, install desktop applications separately.

## Preview setup

From an [existing checkout](../README.md#get-the-repository), review the configuration before trusting it. Even a preview can install mise with your consent.

```sh
cd ~/repos/github/pszponder/config/dotfiles
if command -v mise >/dev/null; then mise trust; fi
./bootstrap.sh --dry-run
```

Without a checkout, the [installer](install.sh) clones the repository and starts bootstrap. Review it first, then run this in a terminal.

```sh
curl -fsSL https://raw.githubusercontent.com/pszponder/config/main/dotfiles/install.sh | bash -s -- --dry-run
cd ~/repos/github/pszponder/config/dotfiles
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

Full setup installs tools, creates directories and configures the development environment. Review backup prompts and set passphrases for any new SSH keys. Open a new shell, then check the installed files.

```sh
mise dot status
```

## Next steps

- [Manage profiles, sync files or recover from conflicts](docs/mise-configuration.md)
- [Set up GitHub SSH](docs/machine-configuration.md#git-and-ssh) · [Shell tools and fonts](docs/machine-configuration.md) · [Colour themes](docs/theming.md)
- [Default apps](docs/default-apps.md) · [Desktop shortcuts](docs/umbriel-keybindings.md) · [Multiplexer bindings](docs/multiplexer-bindings.md)
- [Coding agents](docs/coding-agents.md) · [Home directories](docs/home-directory-structure.md)
