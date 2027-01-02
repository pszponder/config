# Dotfiles

Set up shell tools and optional desktop settings on Linux. Run as your regular user with Bash, Git and curl. On non-NixOS systems, install desktop applications separately.

## Omarchy quickstart

1. Install Omarchy using the guide for your hardware. Back up any data you want to keep before using the full-disk option, which erases the selected drive. [Omarchy installation guide](https://omarchy.org/manual/getting-started/)
2. Log in to the installed desktop and open a terminal as your regular user. Run `omarchy update` and let it finish before setting up dotfiles. A fresh install may ship a version of mise that lacks `--prune-dotfiles`, which setup requires when selecting a profile. Check for the flag before continuing.

   ```sh
   omarchy update
   mise bootstrap --help | grep -F -- --prune-dotfiles
   ```

3. Once the check prints the flag, clone the repository and run the Omarchy workstation bootstrap.

   ```sh
   git clone https://github.com/pszponder/config.git ~/repos/github/pszponder/config
   cd ~/repos/github/pszponder/config
   bash setup.sh dots --role workstation --desktop omarchy
   ```

   Review the setup and backup prompts, including the option to enable Sudoless Docker. The prompt to enable Kanata keyboard remapping defaults to No. For managed files only, add `--only dotfiles` to the setup command.

4. After full setup, open a new terminal, check that the selected profile is `workstation` with `omarchy`, and review the managed files.

   ```sh
   cd ~/repos/github/pszponder/config
   just dots profile
   just dots status
   ```

   Full setup switches the checkout's GitHub remote to SSH. If setup generated a new GitHub key, add `~/.ssh/github/pszponder/personal.pub` to your GitHub account before fetching or pushing. [Git and SSH setup](docs/machine-configuration.md#git-and-ssh)

## Install from GitHub

Review the [installer](../setup.sh), then run it from an interactive terminal as your regular user. It clones the repository into `~/repos/github/pszponder/config` if needed and starts dotfiles setup.

```sh
curl -fsSL https://raw.githubusercontent.com/pszponder/config/main/setup.sh | bash -s -- dots
```

With no flags, setup uses your saved profile or system defaults. With neither, it applies the CLI-only profile. On a fresh Omarchy desktop, run `omarchy update` and check mise as described in the [quickstart](#omarchy-quickstart) before selecting the Omarchy profile explicitly.

```sh
curl -fsSL https://raw.githubusercontent.com/pszponder/config/main/setup.sh |
  bash -s -- dots --role workstation --desktop omarchy
```

Add `--only dotfiles` to skip packages and tools. Setup asks before installing missing mise or trusting an untrusted checkout. The piped command can clone the repository even with `--dry-run`.

## Preview from an existing checkout

Preview requires an installed mise and a trusted [configuration](mise.toml). Review it before granting trust. Preview stops if either prerequisite is missing.

```sh
cd ~/repos/github/pszponder/config
mise -C dotfiles trust
bash setup.sh dots --dry-run
```

## Choose a profile

Run **one** command from the repository root. Append `--dry-run` to preview a specific choice before saving it.

| Machine | Command |
| --- | --- |
| Use the saved profile, detect Omarchy or NixOS defaults, otherwise CLI only | `bash setup.sh dots` |
| CLI only | `bash setup.sh dots --role server` |
| Graphical workstation | `bash setup.sh dots --role workstation` |
| Noctalia and Umbriel | `bash setup.sh dots --role workstation --desktop noctalia` |
| Existing Omarchy desktop | `bash setup.sh dots --role workstation --desktop omarchy` |

Full setup installs tools and creates directories. On Linux outside NixOS, it installs Nix and devenv if missing and sets up the checkout’s [Git hooks](../docs/git-hooks.md). On Omarchy, it also creates missing SSH keys, switches the checkout’s GitHub origin to SSH, and asks whether to install and enable the shared Kanata keyboard remapping service. The default is No. Add `~/.ssh/github/pszponder/personal.pub` to your GitHub account before fetching or pushing over SSH if that key is new.

On a fresh Omarchy desktop, run `just dots omarchy bootstrap` from the repository root. It saves the Omarchy workstation profile, installs apps, sets up services, and applies the shared desktop configuration. After pulling changes on an existing machine, run `just dots omarchy` to sync managed files and apply settings such as the bar, dock, and Catppuccin theme with its Totoro wallpaper. Run `just dots kanata` to apply only Kanata or refresh its keymap. Review backup prompts and set passphrases for any new SSH keys. See the [repository development environment](../docs/development.md) for additional development tools.

The Omarchy profile copies `dots/omarchy/shell.json` into the desktop configuration. Edit the tracked file to share changes to the bar, dock, idle timers, or enabled plugins. Applying dotfiles restores the tracked settings if they have changed on the desktop.

Add a shared launcher with `just dots omarchy webapps add "App Name" https://example.com`. Pass an icon name or URL after the app URL to choose an icon. Use `just dots omarchy webapps remove "App Name"` to record a removal. Both commands edit `dots/omarchy/webapps.json`. Review and commit the diff, then pull on the other machine and run `just dots omarchy webapps sync` or the full `just dots omarchy`. Sync installs missing launchers and removes matching launchers explicitly marked for removal. To replace a URL or icon for an existing launcher, remove the local launcher before syncing the updated entry.

The Omarchy bootstrap installs Helium and makes it the default for links and Omarchy web apps. Run `just dots helium` from the repository root to repeat only this setup. Quit Helium first so the script can update the default profile. It defaults to vertical tabs when the profile has no saved layout. It enables Frameless mode, most-recently-used Ctrl+Tab cycling and session restore. It pins Dark Reader, Bitwarden, Developer Tools and Tab Search while preserving other pins and preferences.

Helium and Chromium share `/etc/chromium/policies/managed/dotfiles.json`. This system-wide policy configures [site searches](../nixconfig/modules/browsers/search-engines.json) and [extensions](../nixconfig/modules/browsers/chromium-extensions.json) for all users. Both browsers use Helium’s Web Store proxy for these installs. Extensions can be disabled. Omarchy manages theme colors separately. Check `helium://policy` after launch.

The Omarchy profile sets VS Code to use GNOME Keyring and package updates. The full bootstrap installs Pywalfox for the current user and applies [Firefox and Zen policies](docs/theming.md#browsers) system-wide. Restart the apps after the first setup.

On Omarchy, press **Super+Shift+Space** to switch the top bar between always visible and auto-hide. In auto-hide mode, move the pointer to the top edge to reveal the bar. It hides shortly after the pointer leaves.

## Everyday maintenance

From the repository root, check which profile setup would use and review pending changes.

```sh
just dots profile
just dots status
just dots diff
```

Run `just dots apply` to write reviewed changes. Use `just dots update` separately to upgrade mise tools within their configured versions. To switch profiles, use the [setup commands](#choose-a-profile).

If setup stopped midway, run `just dots backups` to locate saved files and follow the [recovery guide](docs/mise-configuration.md#preview-and-recovery).

## Next steps

- [Manage profiles, sync files or recover from conflicts](docs/mise-configuration.md)
- [Set up GitHub SSH](docs/machine-configuration.md#git-and-ssh) · [Shell tools and fonts](docs/machine-configuration.md) · [Find files and directories](docs/machine-configuration.md#find-files-and-directories-in-the-terminal) · [Colour themes](docs/theming.md)
- [LazyVim cheat sheet](docs/lazyvim.md)
- [Review diffs with Hunk](docs/hunk.md)
- [Default apps](docs/default-apps.md) · [Desktop shortcuts](docs/umbriel-keybindings.md) · [Multiplexer bindings](docs/multiplexer-bindings.md)
- [Coding agents](docs/coding-agents.md) · [Home directories](docs/home-directory-structure.md)
