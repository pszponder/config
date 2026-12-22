# Changing default apps

The [workstation profile](../dots/mise/config.workstation.toml) links preferences under `${XDG_CONFIG_HOME:-$HOME/.config}` and launchers under `~/.local/bin`.

## Browser and file associations

Find the app’s desktop ID in the `applications/` folders under `${XDG_DATA_HOME:-$HOME/.local/share}` and `XDG_DATA_DIRS`. IDs vary by package.

Edit `[Default Applications]` in [mimeapps.list](../dots/xdg/mimeapps.list). Keep the trailing semicolons. Update all three browser associations together.

```ini
x-scheme-handler/http=firefox.desktop;
x-scheme-handler/https=firefox.desktop;
text/html=firefox.desktop;
```

Check the active handlers. For a file viewer, use the MIME type reported for a real file.

```sh
xdg-mime query default x-scheme-handler/http
xdg-mime query default x-scheme-handler/https
xdg-mime query default text/html
xdg-mime query filetype ./example.pdf
xdg-mime query default application/pdf
```

Umbriel’s `Mod+Shift+Enter` runs the [browser launcher](../dots/bin/browser) using Bash, xdg-mime and GIO. If the wrong browser opens, check the desktop ID and [MIME lookup order](https://specifications.freedesktop.org/mime-apps/latest/).

## Terminal

Put the desktop ID first in [xdg-terminals.list](../dots/xdg/xdg-terminals.list). Test with `xdg-terminal-exec` or `Mod+Enter` in Umbriel.

For [systemd user services](https://www.freedesktop.org/software/systemd/man/latest/environment.d.html), update `TERMINAL` in [60-applications.conf](../dots/environment.d/60-applications.conf). Reload the environment and restart affected services.

```sh
systemctl --user daemon-reload
systemctl --user show-environment | grep '^TERMINAL='
```

## Editor and pager

- For Bash and Zsh, change `EDITOR`, `VISUAL`, and `SUDO_EDITOR` together in [shell/env.sh](../dots/shell/env.sh). Change `PAGER` there if you want a different pager.
- For Fish, update the editor variables in [config.fish](../dots/fish/config.fish).

Open a new shell and run `printenv EDITOR VISUAL SUDO_EDITOR PAGER` to check what that shell exports.

## Apply on another machine

On a [configured workstation](../README.md#choose-a-profile), existing links reflect edits immediately. Restore missing links from the trusted dotfiles checkout with `mise dot apply`. Verify desktop IDs on each machine.
