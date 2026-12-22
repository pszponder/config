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
- [Set up GitHub SSH](docs/machine-configuration.md#git-and-ssh) · [Shell tools and fonts](docs/machine-configuration.md)
- [Default apps](docs/default-apps.md) · [Desktop shortcuts](docs/umbriel-keybindings.md) · [Multiplexer bindings](docs/multiplexer-bindings.md)
- [Coding agents](docs/coding-agents.md) · [Home directories](docs/home-directory-structure.md)

## Themes

See [Adding themes and palettes](docs/themes.md) for step-by-step examples.

Run `theme menu` or press Mod+Shift+T in Umbriel. The picker uses fzf when available and a numbered menu otherwise.

```sh
theme list
theme set catppuccin-latte --dry-run
theme light
theme dark
theme toggle
theme current
theme rollback
theme apply
theme doctor
```

Add or edit directories under [themes](themes) to define palettes, wallpapers and app mappings. See [Adding themes and palettes](docs/themes.md) for examples. The existing preset file supports legacy overrides.

The command uses Bash, GNU coreutils, sed, cmp and flock. Mise installs it on all profiles. Selection is per user and machine. The link under `$XDG_CONFIG_HOME/theme/current` points to generated state under `$XDG_STATE_HOME/theme`. Git delta and LazyVim read this state. The command applies native or generated palettes to bat, Atuin, Codex CLI and btop. Use a recent bat with built-in Latte support. Reopen long-running applications to load changes. A server cannot change the SSH client's terminal background.

On a running Noctalia desktop, the command sets the selected palette, mode, wallpaper and VS Code preferences. Ghostty includes the generated terminal colors. Noctalia renders Umbriel and Luciole. Its mode hook calls `theme sync`. The Omarchy profile delegates desktop changes to `omarchy-theme-set` and leaves btop to Omarchy. SSH and server profiles skip desktop actions.

Only the generated state link changes atomically. If a desktop or application update fails, correct the reported problem and run `theme apply` to retry. Rollback selects the previous preset and does not restore unrelated edits.

### CLI palettes and imports

Edit [the palette files](themes) and run `theme refresh` to regenerate application colors without changing the wallpaper or shell mode. Run `reload` in shells opened before installation. Bash, Zsh and Fish pick up preset changes at the next prompt. The shared file colors cover eza, GNU ls and fd. Fish uses native highlighting. Zsh uses zsh-syntax-highlighting when installed. Starship, tmux and Herdr keep using the terminal palette.

Mise seeds Glow and OpenCode settings only when absent. Glow reads the generated Markdown style. OpenCode uses Catppuccin in system mode. Pi follows the terminal by default. Select **Dotfiles** once in Claude Code's `/theme` menu to use the generated theme. Existing custom settings take priority.

Import a local Omarchy theme directory with a lowercase name. For example, with a checkout of Omarchy in the working directory:

```sh
theme import ./omarchy/themes/tokyo-night dark
theme set tokyo-night
```

Imports use the directory name as the preset ID. The importer reads double-quoted six-digit hex values for background, foreground, accent and color0 through color15 from colors.toml. It copies the first available PNG, JPG, JPEG or WebP background. It ignores executable hooks and app scripts. The imported colors drive Noctalia, fzf, file listings, shell highlights, Glow and the Claude theme. See [application coverage](docs/themes.md#application-coverage) for generated themes and reload behavior. On Omarchy itself, the corresponding native theme must already be installed. Use `just test-themes` from the repository root to exercise the renderer and importer in isolation.
