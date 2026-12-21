# Changing default apps

Edit the files under `dotfiles/dots/` in this checkout. The [Mise workstation profile](../dots/mise/config.workstation.toml) links the desktop config into `${XDG_CONFIG_HOME:-$HOME/.config}` and installs the launchers under `~/.local/bin`. See [Mise profiles](mise-configuration.md#machine-roles) for role selection.

## Browser and file associations

1. Install the new app and find its exact desktop file name, such as `firefox.desktop` or `org.gnome.Loupe.desktop`. Look under the `applications/` subdirectory of `${XDG_DATA_HOME:-$HOME/.local/share}` and each directory in `XDG_DATA_DIRS`. Package sources can use different desktop IDs for the same app.
2. Edit `[Default Applications]` in [mimeapps.list](../dots/xdg/mimeapps.list). When switching browsers, update `x-scheme-handler/http`, `x-scheme-handler/https`, and `text/html` together. For a file viewer, change or add the relevant MIME type, such as `image/png` or `application/pdf`. Keep the trailing semicolon on each app list. Use `xdg-mime query filetype ./example.pdf` if you need to identify a file's MIME type.
3. Query the active defaults and try opening a matching link or file.

   ```sh
   xdg-mime query default x-scheme-handler/http
   xdg-mime query default x-scheme-handler/https
   xdg-mime query default text/html
   xdg-mime query default application/pdf
   ```

Umbriel's `Mod+Shift+Enter` runs the [browser launcher](../dots/bin/browser), which looks up the HTTPS handler and opens it without passing a URL. The launcher uses Bash, `xdg-mime`, and `gio`. The [freedesktop.org MIME Applications specification](https://specifications.freedesktop.org/mime-apps/latest/) defines the association file and its lookup order. If a query returns a different app, check the installed desktop ID and any desktop-specific `*-mimeapps.list` that takes precedence.

## Terminal

Put the new terminal's desktop ID first in [xdg-terminals.list](../dots/xdg/xdg-terminals.list). The terminal must be supported by `xdg-terminal-exec`. Run `xdg-terminal-exec` to verify the selection, or press `Mod+Enter` in Umbriel. For software that reads the `TERMINAL` environment variable from the systemd user environment, also update the executable name in [60-applications.conf](../dots/environment.d/60-applications.conf). Run `systemctl --user daemon-reload`, check the value with `systemctl --user show-environment`, and restart any affected user service. See [systemd environment.d](https://www.freedesktop.org/software/systemd/man/latest/environment.d.html).

## Editor and pager

- For Bash and Zsh, change `EDITOR`, `VISUAL`, and `SUDO_EDITOR` together in [shell/env.sh](../dots/shell/env.sh). Change `PAGER` there if you want a different pager.
- For Fish, update the editor variables in [config.fish](../dots/fish/config.fish).

Open a new shell and run `printenv EDITOR VISUAL SUDO_EDITOR PAGER` to check what that shell exports.

## Apply on another machine

Existing symlinks pick up edits to the checkout. If the links are missing on a configured workstation, run `mise dot apply` from the trusted checkout with the workstation profile active. On a fresh Linux desktop, follow the [workstation bootstrap instructions](../README.md#choose-a-profile), then verify the installed app IDs and defaults on that machine. Desktop shortcuts and terminal selection depend on the desktop and launcher in use.
