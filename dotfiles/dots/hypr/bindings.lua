-- Omarchy loads this after its defaults, which provide Super+W and workspace keys.
hl.config({
  general = { layout = "scrolling" },
  scrolling = { column_width = 0.5, fullscreen_on_one_column = false },
})

o.bind("SUPER + backslash", "Cycle workspace layout", "omarchy-hyprland-workspace-layout-toggle")

o.rebind("SUPER + M", "Toggle maximize", hl.dsp.window.fullscreen({ mode = "maximized" }))
o.rebind("SUPER + SHIFT + M", "Toggle fullscreen", hl.dsp.window.fullscreen({ mode = "fullscreen" }))

o.rebind("SUPER + H", "Focus window left", hl.dsp.focus({ direction = "l" }))
o.rebind("SUPER + J", "Focus window down", hl.dsp.focus({ direction = "d" }))
o.rebind("SUPER + K", "Focus window up", hl.dsp.focus({ direction = "u" }))
o.rebind("SUPER + L", "Focus window right", hl.dsp.focus({ direction = "r" }))

o.bind("SUPER + SHIFT + H", "Swap window left", hl.dsp.window.swap({ direction = "l" }))
o.bind("SUPER + SHIFT + J", "Swap window down", hl.dsp.window.swap({ direction = "d" }))
o.bind("SUPER + SHIFT + K", "Swap window up", hl.dsp.window.swap({ direction = "u" }))
o.bind("SUPER + SHIFT + L", "Swap window right", hl.dsp.window.swap({ direction = "r" }))

o.bind("SUPER + bracketleft", "Move window into previous column", hl.dsp.layout("consume"))
o.bind("SUPER + bracketright", "Move window into its own column", hl.dsp.layout("promote"))

-- Omarchy already binds Super+Enter and Super+Shift+Enter to the default terminal and browser.
local keyboard = require("default.hypr.keyboard")

o.bind("SUPER + B", "Browser", { omarchy = "browser" })
o.bind("SUPER + E", "Default file manager", 'xdg-open "$HOME"')
o.bind("SUPER + N", "Obsidian", { launch = "obsidian", focus = "^obsidian$" })
o.rebind("SUPER + SHIFT + " .. keyboard.key("SLASH"), "Keybindings", { menu = "learn.keybindings" })
