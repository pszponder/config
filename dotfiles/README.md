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
| Use the saved profile, detect Omarchy or NixOS defaults, otherwise CLI only | `./bootstrap.sh` |
| CLI only | `./bootstrap.sh --role server` |
| Graphical workstation | `./bootstrap.sh --role workstation` |
| Noctalia and Umbriel | `./bootstrap.sh --role workstation --desktop noctalia` |
| Existing Omarchy desktop | `./bootstrap.sh --role workstation --desktop omarchy` |

Full setup installs tools and creates directories. On Linux outside NixOS, it installs Nix and devenv if missing and sets up the checkout’s [Git hooks](../docs/git-hooks.md). On Omarchy, it also creates missing SSH keys, switches the checkout’s GitHub origin to SSH, and starts the shared Kanata keyboard remapping service with `sudo`. Add `~/.ssh/github/pszponder/personal.pub` to your GitHub account before fetching or pushing over SSH if that key is new.

The Omarchy bootstrap applies the Catppuccin theme and its Totoro wallpaper. From `dotfiles/`, run `mise run bootstrap-omarchy` to repeat just that setup, or `mise run bootstrap-kanata` to apply only the Kanata setup or refresh its keymap. Review backup prompts and set passphrases for any new SSH keys. See the [repository development environment](../docs/development.md) for additional development tools.

```sh
mise dot status
```

## Next steps

- [Manage profiles, sync files or recover from conflicts](docs/mise-configuration.md)
- [Set up GitHub SSH](docs/machine-configuration.md#git-and-ssh) · [Shell tools and fonts](docs/machine-configuration.md) · [Colour themes](docs/theming.md)
- [Default apps](docs/default-apps.md) · [Desktop shortcuts](docs/umbriel-keybindings.md) · [Multiplexer bindings](docs/multiplexer-bindings.md)
- [Coding agents](docs/coding-agents.md) · [Home directories](docs/home-directory-structure.md)
