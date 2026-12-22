# Adding themes and palettes

Press **Mod+Shift+T** or run `theme picker` for the centered floating picker in Umbriel. Use `theme menu` inside an existing terminal. Type to filter, Enter to apply or Esc to cancel. Use `theme rollback` to return to the last selection.

## Add a theme in the repository

Copy a directory under [dotfiles/themes](../themes) to a new name. That name becomes the preset ID. Each directory contains `theme.toml` and `colors.toml`, with an optional `vscode.json` and `backgrounds/` directory. For example, from the repository root:

```sh
cp -R dotfiles/themes/catppuccin-mocha dotfiles/themes/forest-night
cp ~/Pictures/forest.png dotfiles/themes/forest-night/backgrounds/
```

Set `wallpaper = "forest.png"` in the copied `theme.toml`, then run `theme set forest-night`. The other fields are `mode` (`light` or `dark`), optional `omarchy` (the installed native theme name, defaulting to the ID), and optional `noctalia_builtin` (currently `Catppuccin`). Omit `noctalia_builtin` if you want Noctalia to use your edited palette. Update or remove `vscode.json` if you change the palette.

Noctalia reads the image directly from the directory. Omit the wallpaper field to keep the current image. On an Omarchy workstation, the native theme supplies the wallpaper. Older five-column preset files can still reference images you keep under ~/Pictures/wallpapers.

## Create a new palette

Start with a copy of [Mocha](../themes/catppuccin-mocha/colors.toml) or [Latte](../themes/catppuccin-latte/colors.toml). From the repository root:

```sh
mkdir -p ~/themes/forest/backgrounds
cp dotfiles/themes/catppuccin-mocha/colors.toml ~/themes/forest/colors.toml
sed -i 's/^accent = .*/accent = "#89d6a3"/' ~/themes/forest/colors.toml
cp dotfiles/themes/catppuccin-mocha/backgrounds/catppuccin-mocha.png ~/themes/forest/backgrounds/forest.png
theme import ~/themes/forest dark
theme list
theme set forest
```

The folder name becomes the picker entry. Import copies files into local state. Editing the source afterward has no effect. To try a revision, copy the folder under a new ID and import it again. Import separately on each host.

For the numbered format, keep double-quoted `#rrggbb` values for `background`, `foreground`, `accent` and `color0` through `color15`. The numbered colors follow ANSI order, with the bright set starting at 8. `surface` sets the selection background in fzf. Test contrast with `theme menu`, `ls` and `glow`. If you edit the built-in palettes directly, run `theme refresh` and reload the shell to reread the same preset.

## Import an existing Omarchy theme

Use a local directory containing `colors.toml` in the format above. For example, if you have an Omarchy checkout with a nord directory:

```sh
theme import ~/omarchy/themes/nord dark
theme set nord
```

The first matching image under `backgrounds/` is copied in PNG, JPG, JPEG, then WebP order. Without an image Noctalia keeps the current wallpaper. Scripts are ignored. On an actual Omarchy desktop, install the matching native theme separately before switching.

Custom and imported colors apply to Noctalia, fzf, file listings, shell highlighting, Glow and the Claude theme. See [application coverage](#application-coverage) for the other integrations. Each import has one mode. To offer a light and a dark version, import two distinct directories and choose them in the picker.

## Bundled Omarchy presets

Use `theme set gruvbox`, `theme set tokyo-night` or `theme set gruvbox-light` directly. All three are in the picker. No import is needed.

| Preset | Mode | Palette | Wallpaper |
| --- | --- | --- | --- |
| gruvbox | Dark | [Omarchy Gruvbox](https://github.com/omacom/omarchy/blob/06c4b7aeb1ec90ba05de04a92393fb48a7006331/themes/gruvbox/colors.toml) | [1-grubox.jpg](https://github.com/omacom/omarchy/tree/v3.3.0/themes/gruvbox/backgrounds) |
| tokyo-night | Dark | [Omarchy Tokyo Night](https://github.com/omacom/omarchy/blob/06c4b7aeb1ec90ba05de04a92393fb48a7006331/themes/tokyo-night/colors.toml) | [Lakeside sunset](https://github.com/omacom/omarchy/tree/v3.3.0/themes/tokyo-night/backgrounds) |
| gruvbox-light | Light | [Kushal0924's Gruvbox Light](https://github.com/Kushal0924/omarchy-gruvbox-light-theme/tree/17676c51a28699a6da2f82756dd19e135aa68e28) | [Knights.png](https://github.com/Kushal0924/omarchy-gruvbox-light-theme/blob/17676c51a28699a6da2f82756dd19e135aa68e28/backgrounds/Knights.png) |

The renderer accepts Omarchy's named colors using its [Ghostty mapping](https://github.com/omacom/omarchy/blob/06c4b7aeb1ec90ba05de04a92393fb48a7006331/default/themed/ghostty.conf.tpl) as well as numbered ANSI colors. See the [Omarchy license](../dots/theme/LICENSE.omarchy). Gruvbox Light adds a contrasting selection surface for the picker.

## Application coverage

Use `theme current` to check the preset. Use `theme refresh` to rewrite generated files and reapply app settings. Use `theme apply` to include the Noctalia palette, mode and wallpaper. A change of preset within the same mode still regenerates the colors.

| App | How to see changes |
| --- | --- |
| Codex CLI | Custom presets generate `$CODEX_HOME/themes/dotfiles-<id>.tmTheme`. Check `/theme` or reopen Codex. The setting controls syntax highlighting. The terminal supplies the background. Codex desktop and the VS Code extension have separate appearance controls. |
| Ghostty | The managed config includes `../theme/current/ghostty.conf`. On Linux the switcher requests a reload from Ghostty processes with a reload handler. Use Ctrl+Shift+, if needed. |
| VS Code | Bundled presets use Omarchy-style extension and theme mappings. The switcher installs missing extensions and selects their native theme. Unmapped palettes use generated colors. Enable disabled theme extensions in VS Code’s Extensions view and check workspace or profile settings if the theme differs. |
| Obsidian | Enable Settings → General → Advanced → Command line interface once. On NixOS the command is already on PATH, so skip executable registration if it reports Electron. The switcher enables the dotfiles-palette snippet in each open vault, checks its live light/dark mode and verifies the computed background. The base theme name can still say Catppuccin. Run `theme refresh` after opening a new vault. |
| Firefox | The stylesheet fallback styles tabs and toolbars after a full browser restart. It requires `toolkit.legacyUserProfileCustomizations.stylesheets`, enabled by this repository’s NixOS defaults. Existing userChrome.css files need `@import url("dotfiles-palette.css");` at the top. With the Noctalia Pywalfox template configured the switcher clears its own static override so live browser colors can show through. |
| Neovim | Open a new LazyVim session. Custom palettes set highlight groups using the palette JSON. Tokyo Night also loads the installed plugin when available. |
| bat and delta | The next command picks up the preset. Gruvbox uses the native syntax theme when both installed tools support it. Other custom presets use a generated TextMate theme. If bat was installed after the switch, run `theme refresh`. |
| Atuin and btop | Start a new process to read the generated dotfiles theme. Omarchy owns btop on its own profile. |

Desktop settings apply in a local graphical session. SSH and server profiles skip them. Omarchy delegates desktop changes to its own switcher. Generated Obsidian and Firefox files live outside this repository. To opt out of those integrations, remove the generated snippet or CSS import and disable the corresponding call in `dots/theme/apply.sh`.

### Checking running applications

On Noctalia workstations the Chromium-based template writes the surface color to Chrome's `BrowserThemeColor` policy. Chrome derives its own browser colors from it. Web pages and Dark Reader are independent. After the first NixOS switch, run `theme apply`, then check `theme doctor` and `chrome://policy`. Select **Reload policies** if Chrome still shows the previous color.

The NixOS rule gives `piotr` write access to `/etc/opt/chrome/policies/managed/noctalia-color.json`. This is for a personal workstation. Chrome applies the file to every user and profile and accepts other policy keys in it. The separate NixOS policy file stays read-only.

Run `theme doctor` for the selected preset, Codex syntax setting, Firefox integration and Obsidian CLI status. Check `obsidian snippets:enabled` for `dotfiles-palette` in the running vault. Check `/theme` inside a running Codex CLI session to see the syntax theme it actually loaded. For example, select `dotfiles-gruvbox` after setting Gruvbox. The command line, menus and session chrome can retain the same colors even when the syntax preview changes.

For live Firefox updates on Noctalia, use the [Noctalia Firefox integration](https://docs.noctalia.dev/noctalia/theming/app-theming/#firefox). It requires the Pywalfox browser extension and the Pywalfox community template in Noctalia. The NixOS Firefox policy installs Pywalfox and the Noctalia profile enables its community template. After switching the NixOS generation, quit Firefox completely, reopen it and check `theme doctor`. Use `noctalia firefox-theme update` to resend the current colors. The template replaces the shared Pywal cache at `~/.cache/wal/colors.json`. After enabling both, run `theme apply` and restart Firefox once to pick up the native messaging host and release any previously loaded CSS. Noctalia provides that host.

### Additional desktop apps and Vim

- **Vim and gVim** read the current palette at startup. Use `:ThemeReload` in an open Vim session after a switch.
- **Zed** receives a Noctalia theme family. New managed settings select Noctalia Dark and Noctalia Light in system mode. If you already have a Zed settings file, select those variants in the editor's theme settings.
- **GTK 3 and 4** load generated stylesheets. Reopen an app if it caches its stylesheet.
- **LibreOffice** receives a user theme extension. Close LibreOffice before switching or reapplying the theme so the installer can update it. Reopen LibreOffice to see the result. The template needs Python, ZIP and LibreOffice's unopkg.
- **Herdr** loads generated custom UI colors and reloads its server configuration when possible. **Herdr App** needs the generated `noctalia` theme selected once per appearance and layout.
- **OpenCode** uses the built-in theme named by the preset’s optional `opencode` field in `theme.toml`. Unmapped presets use the terminal palette. Reopen a running client if it caches the previous theme.
