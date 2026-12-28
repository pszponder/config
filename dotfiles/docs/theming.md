# Colour themes

One palette colours your CLI and desktop apps on every machine. The `theme` command uses Omarchy's theme format, so most themes from the [Omarchy theme gallery](https://themes.omarchy.org/) work unchanged. Bootstrap applies Catppuccin Mocha to a machine without a theme.

## Switch themes

| Task | Command |
| --- | --- |
| Switch between light and dark | `theme toggle`, or Super+Alt+T on Noctalia |
| Pick a theme from a list with a palette preview | `theme menu`, or Super+Shift+T on Noctalia |
| Use the default theme for a mode unless the current one has it | `theme mode light` · `theme mode dark` |
| Apply a theme | `theme set catppuccin-latte` or `theme set "Catppuccin Latte"` |
| List themes or show the current one | `theme list` · `theme current`. On Omarchy the list includes Omarchy's themes. |
| Apply the current theme again after editing a template | `theme refresh` |
| Sync the desktop (refresh on Omarchy) | `theme sync` |
| Install a gallery theme | `theme install https://github.com/<owner>/omarchy-<name>-theme` |
| Remove an installed theme | `theme remove <name>` |
| Recolour the terminal you are in, for example over SSH | `theme osc` |
| Select the theme once in an app that keeps its own choice | `theme activate claude`, `pi`, `zed`, `obsidian` or `herdr` |

On [Omarchy](#omarchy), `theme menu` opens the native picker. On other desktops it uses fzf and starts on the current theme. Enter applies the highlighted theme and Esc closes the list. Without fzf it shows a numbered list. From a desktop shortcut it opens in a terminal through `xdg-terminal-exec`; if the switch fails, that window waits for Enter.

`theme toggle` switches within the active pair of themes. The standalone pairs are Catppuccin Mocha and Latte, Gruvbox and Gruvbox Light, and Tokyo Night and Tokyo Day. For a theme without a paired variant, it uses the default for the opposite mode. Set the standalone defaults in `~/.config/theme/config.toml` using the keys from [config.toml](../dots/theme/config.toml).

## How a standalone switch works

A theme is a folder with a `colors.toml` palette, as in [catppuccin](../dots/theme/themes/catppuccin). `theme set` takes these steps.

1. Copies the theme into a staging folder and fills every [template](../dots/theme/themed) the theme does not ship itself.
2. Swaps the result into `~/.local/state/theme/current/theme` and writes the name to `current/theme.name`.
3. Links a background from the theme's `backgrounds/` or `~/.config/theme/backgrounds/<theme>/` to `current/background`.
4. Runs each app setter, then any scripts in `~/.config/theme/hooks/theme-set.d/`. Each hook receives the theme name.

Setters skip apps that are not installed, so servers and workstations run the same command. Discord is not themed and keeps its own light or dark theme.

Wallpapers live only in each theme's `backgrounds/` folder, or in `~/.config/theme/backgrounds/<theme>/` for your own. Desktops that keep the wallpaper's path, such as Noctalia and GNOME, get the file in that folder, because `current/theme` is replaced on every switch.

| App | Reads | On a switch |
| --- | --- | --- |
| Neovim | `neovim.lua`, through [colorscheme.lua](../dots/nvim-lazyvim/lua/plugins/colorscheme.lua) | Running sessions switch within a second. |
| bat, delta | `bat.tmTheme` as the `dotfiles` theme, `delta.gitconfig` through [git/config](../dots/git/config) | The bat cache is rebuilt. |
| btop, Atuin | `btop.theme`, `atuin.toml` as the `dotfiles` theme | btop reloads. Atuin reads it at the next search. |
| fzf | `fzf.opts`, through [env.sh](../dots/shell/env.sh) | New shells use it. |
| Claude Code, Pi | `claude.json`, `pi.json`, copied into each app's theme folder | Claude Code reloads it while running. Run `theme activate` once per app. |
| tmux, Starship, Herdr, eza | The terminal's 16 colours | They change with the terminal. |
| opencode | The `system` theme from [cli.json](../dots/opencode/cli.json), which reads the terminal's colours | Running sessions reload. |
| Zed | `zed.json`, copied to `~/.config/zed/themes/dotfiles.json` as the `Dotfiles` theme | Zed reloads it while running. Run `theme activate zed` once. |
| Obsidian | `obsidian.css`, copied into each vault as the `Dotfiles` theme | Run `theme activate obsidian` once. New vaults get it at the next switch. |
| Herdr desktop app | `herdr-app.json`, copied to Herdr's themes as `dotfiles` | Herdr reloads it while running. Run `theme activate herdr` once. |
| Codex | `bat.tmTheme`, linked as `$CODEX_HOME/themes/dotfiles.tmTheme` | The [config template](../dots/codex/config.toml.tera) selects `tui.theme = "dotfiles"`, which Codex loads from that file. New sessions use it. |
| Ghostty | `ghostty.conf`, through `config-file` in [config.ghostty](../dots/ghostty/config.ghostty) | Running terminals reload. |
| VS Code, VSCodium, Cursor | The marketplace theme named in `vscode.json`, or a generated `Dotfiles` theme from `vscode-theme.json` | `workbench.colorTheme` changes. The marketplace extension is installed if missing. Editors without a config directory are skipped. |
| GTK and portal apps, GNOME | The palette's `mode` and the background | `color-scheme`, `gtk-theme` and GNOME's wallpaper change through `gsettings`, inside a desktop session only. |
| Noctalia | The palette named in `noctalia-palette`, or the generated `noctalia.json`, plus the mode and background | `noctalia msg` sets only the values that differ. |
| Firefox | `pywal-colors.json`, copied to `~/.cache/wal/colors.json` for the Pywalfox add-on | Pywalfox recolours open windows. See [Browsers](#browsers). |
| Chromium, Chrome, Brave | `chromium-color`, a tinted background set as the `BrowserThemeColor` policy | Running browsers reload their policies. See [Browsers](#browsers). |

The bundled Catppuccin themes ship the upstream Catppuccin files for btop, bat, Atuin and fzf, and use the Catppuccin VS Code extension. Other themes get those files from the templates.

Gruvbox and Tokyo use `secondary_foreground` for comments, secondary text and ANSI bright black. Their `active_selection_background` feeds the shared selection colors. Apps with a selected-text setting use `selection_foreground`, which defaults to `bright_foreground`.

The generated Obsidian theme colours headings, emphasis, list markers, indentation guides and task decorations from the active palette. Catppuccin uses sapphire for bold, level-five headings and list markers. Other palettes use `blue` by default and can set `obsidian_bold` to override it. A theme that supplies its own `obsidian.css` controls these styles through that file.

## Noctalia

The theme command owns Noctalia's palette, mode and wallpaper. It sets them through IPC, which Noctalia saves in `~/.local/state/noctalia/settings.toml`. The `[theme]` values in [config.toml](../dots/noctalia/config.toml) only cover the first start.

- **Super+Alt+T** runs `theme toggle`, and **Super+Shift+T** opens `theme menu`.
- **Noctalia's own switch** (or its `auto` schedule) runs the `theme_mode_changed` hook, which calls `theme mode`. The default theme for the new mode is applied unless the current theme already has that mode. Setting the mode from the theme command fires the same hook, which then does nothing.
- **When Noctalia starts**, the `started` hook runs `theme sync`, which catches up on switches made while Noctalia was not running.
- **Palette**: the bundled Catppuccin themes name Noctalia's built-in `Catppuccin` palette in `noctalia-palette`. Other themes get `palettes/Dotfiles.json`, rendered from their colours. An installed theme can name a `builtin` or `community` palette.
- **Wallpaper**: Noctalia gets the theme's background from its source folder.

An existing Noctalia session can have saved template selections that override `config.toml`. Before applying these dotfiles, check `noctalia msg config-get theme.templates`. If Noctalia was theming apps directly, run these commands to give the theme command control. A Noctalia app template can edit a symlinked config in the checkout when the palette changes.

```sh
noctalia msg config-set theme.templates.enable_community_templates false
noctalia msg config-set theme.templates.builtin_ids '["luciole", "umbriel"]'
```

## Omarchy

Omarchy renders the theme itself. You can use its menu or run `omarchy theme set catppuccin`. The [CLI shortcuts](../dots/omarchy/theme) let `theme set`, `theme menu`, `theme refresh` and `theme color` use the same backend. The Omarchy profile works without `dots/theme/`, the `theme` command or `~/.local/state/theme/`.

- Mise links [five templates](../dots/omarchy/themed) into `~/.config/omarchy/themed/`. Omarchy writes their output to `~/.local/state/omarchy/current/theme/` alongside its built-in files.
- Ghostty, fzf and Neovim read the native files directly. Neovim watches the native `theme.name`. btop selects the native `current` theme.
- The [theme hook](../dots/omarchy/hooks/theme-set.d/50-dotfiles) links Atuin, Bat, btop, Codex and Delta to those files, rebuilds Bat’s cache and updates Pywalfox. Git includes `~/.local/state/dotfiles/delta.gitconfig`, a link maintained by whichever backend is active.
- Omarchy publishes an Obsidian theme in each vault. The hook switches vaults using the previous `Dotfiles` theme to `Omarchy`. To opt in a different vault, select **Omarchy** under **Settings → Appearance**. Run `theme activate obsidian` to select it in every vault.
- Omarchy handles VS Code’s colour theme, Claude, Pi, Herdr and Chromium browsers. VS Code’s file icon theme is a separate preference. The bootstrap installs Omazed and runs `omazed setup` for Zed’s theme and font hooks.
- `theme list` shows the native catalogue. Install additional themes through `omarchy theme install` or `theme install`. The toggle uses the paired variant when installed and falls back to Catppuccin Mocha or Latte. Refreshing the active theme preserves the wallpaper.

After adding a template, run `mise dot apply ~/.config/omarchy/themed`. After editing an existing one, run `omarchy theme refresh`. Shared templates use the palette keys both renderers understand.

Set `DOTFILES_THEME_STANDALONE=1` to exercise the standalone backend on a machine with Omarchy installed. The tests use this to isolate temporary homes from desktop commands.

## Browsers

On Omarchy, [browser-policies.sh](../scripts/browser-policies.sh) writes `/etc/firefox/policies/policies.json` and `/etc/zen/policies/policies.json`. These apply to **all users**. Gecko reads them before the package distribution files. The script merges package and local policies, backs up changed files with a `~` suffix and leaves package files untouched. Run `bash dotfiles/scripts/browser-policies.sh` from the repository root to refresh the merge after package defaults change. Restart each browser and open `about:policies` to inspect the result.

The [shared Firefox policies](../../nixconfig/modules/browsers/firefox-policies.json) include strict tracking protection, HTTPS-only mode, uBlock filter lists and eight force-installed extensions. [Search shortcuts](../../nixconfig/modules/browsers/search-engines.json) also feed Chrome on NixOS. Zen keeps its own home page, messaging and sidebar settings. The Omarchy bootstrap registers the Pywalfox host in `~/.mozilla/native-messaging-hosts` for both browsers. Each additional desktop user needs their own native host.

The bundled Catppuccin themes use the same mauve accent as Noctalia in both modes. Firefox uses the accent directly. Chromium browsers generate shades from the palette background tinted with 12% accent, so the frame follows the theme's light or dark mode. Dark Reader controls web page colours.

- **Firefox** uses the [Pywalfox](https://github.com/Frewacom/pywalfox) add-on, which reads `~/.cache/wal/colors.json`. The dotfiles fill the accent slots used by Pywalfox's default palette templates in both modes. If you customised the palette templates, reset them in Pywalfox's settings. If a static Firefox theme is active, select **System theme — auto** in **Add-ons and themes**, then click **Fetch Pywal colors** in Pywalfox. On NixOS the [Firefox module](../../nixconfig/modules/browsers/firefox.nix) installs the add-on, and the [browser theme module](../../nixconfig/modules/browsers/theme-policy.nix) installs its native host. Outside NixOS and Omarchy, install the add-on, install the `pywalfox` Python package (for example `pipx install pywalfox`) and run `pywalfox install` once.
- **Chromium, Chrome and Brave** take the toolbar colour from a managed policy in `/etc/chromium`, `/etc/opt/chrome` or `/etc/brave`. Only root can write there, so the theme command runs a root helper, `theme-browser-policy`, through `sudo -n`. On NixOS, [theme-policy.nix](../../nixconfig/modules/browsers/theme-policy.nix) installs the helper with one passwordless sudo rule: wheel users, as root, that helper only, with a single six-digit hex colour. Without the rule, `theme set` prints a notice and leaves the browsers alone. On Omarchy, `omarchy-theme-set` writes the same policy.
- **Dark Reader**: set _Automation → System colour scheme_ once, so pages follow the GTK light or dark mode.

If Noctalia previously themed your browsers, check for two overrides before testing the new setup:

- Firefox can prefer `~/.mozilla/native-messaging-hosts/pywalfox.json` over the system manifest. If its `path` points to Noctalia, move the file to a backup location and restart Firefox so it loads the NixOS Pywalfox host.
- Chrome can report a `BrowserThemeColor` conflict in `chrome://policy` if a legacy `noctalia-color.json` also sets it. Back up that file and remove its `BrowserThemeColor` entry from the managed policy directory so `dotfiles-theme.json` supplies the color.

## Add a theme

- **From the gallery on standalone systems**: `theme install <git-url>` clones into `~/.config/theme/themes/<name>` and applies it. A theme from a repository cannot supply Lua, terminal configs, `vscode.json` or symlinks, because those run code or read other files. The templates replace them.
- **Your own**: create `~/.config/theme/themes/<name>/colors.toml` with at least `background`, `foreground`, `accent` and the eight base colours. Add `mode = "light"` for a light theme. Put wallpapers in its `backgrounds/` folder.
- **On every machine**: copy the folder into [dots/theme/themes](../dots/theme/themes) and commit it. Keep its LICENSE.

A folder in `~/.config/theme/themes` with the same name as a bundled theme overrides the bundled files. On Omarchy, the native palette takes precedence for every theme.

## Add an app

1. Add `<file>.tpl` to [dots/theme/themed](../dots/theme/themed). Use `{{ background }}`, `{{ accent_strip }}` (no `#`), `{{ red_rgb }}` (`r,g,b`) or `{{ mix background red 20% }}`. An optional key can use a fallback such as `{{ secondary_foreground or muted }}`. `theme color --all` lists every key.
2. Point the app's config at `~/.local/state/theme/current/theme/<file>`, or link the file where the app looks for themes.
3. If the app must be told to reload, add a `theme-set-<app>` script to [dots/theme/bin](../dots/theme/bin) and list it in `THEME_COMMANDS` in [theme-set](../dots/theme/bin/theme-set).

For an app only one machine uses, put the template in `~/.config/theme/themed/` and the reload in `~/.config/theme/hooks/theme-set.d/`.

Run `just test-theme` from the repository root after changing a template or setter.

## Design

- **Dotfiles manage app settings** on all profiles. Omarchy controls the appearance of apps it supports.
- **One desktop backend per profile** applies the palette, light or dark mode and wallpaper. It uses `noctalia msg` on Noctalia, hands off to `omarchy-theme-set` on Omarchy and uses `gsettings` for GNOME's light or dark mode and wallpaper.
- **Browsers** use a tinted palette background through Chromium policy and the palette accent through Pywalfox in Firefox. Web pages follow light or dark mode through Dark Reader.

| Step                                                   | Status |
| ------------------------------------------------------ | ------ |
| `theme` command and CLI apps                           | Done   |
| Omarchy profile owns Ghostty, btop and `.bashrc`       | Done   |
| Ghostty, VS Code, GNOME light or dark mode             | Done   |
| Noctalia backend, wallpapers in themes and Super+Alt+T | Done   |
| Omarchy backend                                        | Done   |
| Desktop apps: Zed, Obsidian, Herdr, opencode and Codex | Done   |
| Browsers                                               | Done   |
| `theme menu` picker                                    | Done   |

## Credits

The scripts in [dots/theme/bin](../dots/theme/bin) and several templates are copied or adapted from [Omarchy](https://github.com/omacom/omarchy) under the [MIT license](../dots/theme/LICENSE-omarchy). The bundled app files come from [Catppuccin](https://github.com/catppuccin) under the MIT license.

The Tokyo Night wallpaper is Liftoff Sunset from Tokyo Liftoff, based on a SpaceX photograph. The Tokyo Day wallpaper is an ImageGen daylight edit of the same artwork. See the [Tokyo Liftoff artwork credits](https://github.com/tcballard/omarchy-theme-tokyo-liftoff/blob/5804417e53ebf667823fc77ab130dd4f0cb6a5ed/CREDITS.md#backgrounds01-liftoff-sunsetpng).
