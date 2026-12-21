# Umbriel and Noctalia keybindings

Press **Mod+/** to open Umbriel’s cheatsheet for the active bindings. The shortcuts are defined in [Umbriel’s config](../dots/umbriel/config.toml).

## Windows, columns, and tabs

| Shortcut | Action |
| --- | --- |
| Mod+H / L | Focus left / right |
| Mod+J / K | Focus down / up |
| Mod+Shift+H / L | Swap the focused window with the window to the left / right |
| Mod+Ctrl+H / L | Move a single window into the left / right column, or split a window out of a shared column in that direction |
| Mod+Shift+J / K | Move a window down / up in its column, including into or out of a tab group |
| Mod+W | Group vertically stacked windows as tabs, or ungroup tabs into visible rows |
| Mod+Shift+W | Cycle to the next tab |
| Mod+Ctrl+J / K | Move the active tab later / earlier in the group |
| Mod+M | Cycle the focused column between half and full width |
| Mod+Ctrl+T | Toggle the focused window between tiled and floating |
| Mod+Q | Close the focused window |

To stack two side-by-side windows, focus the right window and press **Mod+Ctrl+H**. Both windows are visible in the same column. Press **Mod+W** to show them as tabs, and press it again to restore the visible rows. To pull one tab out above or below its group, focus it and press **Mod+Shift+K** or **Mod+Shift+J**.

## Themes and wallpapers

| Shortcut       | Action                                                          |
| -------------- | --------------------------------------------------------------- |
| Mod+Ctrl+W     | Open the [theme menu](machine-configuration.md#noctalia-colors) |
| Mod+Ctrl+Alt+W | Browse wallpapers in the selected collection                    |
| Mod+Ctrl+Alt+R | Scan for new images and cycle within a collection               |
| Mod+Alt+W      | Open the native wallpaper picker                                |
| Mod+Alt+R      | Advance to the next wallpaper globally                          |
| Mod+Alt+T      | Toggle light and dark mode                                      |

## Apps and workspaces

| Shortcut | Action |
| --- | --- |
| Mod+Space | Open Noctalia Launcher |
| Mod+Enter | Open the default terminal |
| Mod+Shift+Enter | Open the browser set by `BROWSER` in [60-applications.conf](../dots/environment.d/60-applications.conf) |
| Mod+F | Open Luciole Files |
| Alt+Tab / Alt+Shift+Tab | Cycle through recently used windows forward / backward |
| Mod+1–9 | Switch to a numbered workspace on the current output |
| Mod+Shift+1–9 | Move the focused window to a numbered workspace on the current output |
| Mod+O | Toggle the workspace overview |
| Mod+Alt+Space | Toggle the scratchpad |
