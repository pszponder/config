# Umbriel and Noctalia keybindings

Press **Mod+?** (**Mod+Shift+/**) to open Umbriel’s keyboard shortcut menu. The shortcuts are defined in [Umbriel’s config](../dots/umbriel/config.toml).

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
| Mod+Shift+M | Toggle fullscreen |
| Mod+Ctrl+T | Toggle the focused window between tiled and floating |
| Mod+Q | Close the focused window |

To stack two side-by-side windows, focus the right window and press **Mod+Ctrl+H**. Both windows are visible in the same column. Press **Mod+W** to show them as tabs, and press it again to restore the visible rows. To pull one tab out above or below its group, focus it and press **Mod+Shift+K** or **Mod+Shift+J**.

## Appearance

Press Mod+Alt+T to switch between light and dark variants of the active theme. Unpaired themes switch to the default for the opposite mode. The shortcut runs `theme toggle`, which recolours the apps and Noctalia and applies the theme's wallpaper if it has one. See [colour themes](theming.md).

## Apps and workspaces

| Shortcut | Action |
| --- | --- |
| Mod+Space | Open Noctalia Launcher |
| Mod+Enter | Open the default terminal |
| Mod+Shift+Enter | Open the default HTTPS browser from [mimeapps.list](../dots/xdg/mimeapps.list) |
| Mod+F | Open Luciole Files |
| Mod+N | Open Obsidian |
| Alt+Tab / Alt+Shift+Tab | Cycle through recently used windows forward / backward |
| Mod+1–9 | Switch to a numbered workspace on the current output |
| Mod+Shift+1–9 | Move the focused window to a numbered workspace on the current output |
| Mod+O | Toggle the workspace overview |
| Mod+Alt+Space | Toggle the scratchpad |
