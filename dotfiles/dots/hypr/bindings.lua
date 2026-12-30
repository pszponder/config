-- Omarchy loads this after its defaults, which provide Super+W and workspace keys.
hl.config({
  general = { layout = "scrolling" },
  binds = { movefocus_cycles_fullscreen = true },
  scrolling = { column_width = 0.5, fullscreen_on_one_column = true, explicit_column_widths = "0.5, 1.0" },
})

o.bind("SUPER + backslash", "Cycle workspace layout", "omarchy-hyprland-workspace-layout-toggle")

o.rebind("SUPER + M", "Toggle scrolling column width", function()
  local window = hl.get_active_window()
  local workspace = hl.get_active_workspace()
  if not window or window.floating or not workspace or workspace.tiled_layout ~= "scrolling" then
    return
  end

  if window.fullscreen ~= 0 then
    hl.dispatch(hl.dsp.window.fullscreen_state({ internal = 0, client = 0 }))
    hl.dispatch(hl.dsp.layout("colresize 0.5"))
  else
    hl.dispatch(hl.dsp.layout("colresize +conf"))
  end
end)
o.rebind("SUPER + SHIFT + M", "Toggle fullscreen", hl.dsp.window.fullscreen({ mode = "fullscreen" }))

o.rebind("SUPER + H", "Focus window left", hl.dsp.focus({ direction = "l" }))
o.rebind("SUPER + J", "Focus window down", hl.dsp.focus({ direction = "d" }))
o.rebind("SUPER + K", "Focus window up", hl.dsp.focus({ direction = "u" }))
o.rebind("SUPER + L", "Focus window right", hl.dsp.focus({ direction = "r" }))

o.bind("SUPER + SHIFT + H", "Swap window left", hl.dsp.window.swap({ direction = "l" }))
o.bind("SUPER + SHIFT + J", "Swap window down", hl.dsp.window.swap({ direction = "d" }))
o.bind("SUPER + SHIFT + K", "Swap window up", hl.dsp.window.swap({ direction = "u" }))
o.bind("SUPER + SHIFT + L", "Swap window right", hl.dsp.window.swap({ direction = "r" }))

o.rebind("SUPER + T", "Stack with right column or unstack", hl.dsp.layout("consume_or_expel next"))
o.bind("SUPER + ALT + T", "Toggle window floating/tiling", hl.dsp.window.float({ action = "toggle" }))
o.bind("SUPER + bracketleft", "Pull window from right column", hl.dsp.layout("consume"))
o.bind("SUPER + bracketright", "Move window into its own column", hl.dsp.layout("promote"))

-- Omarchy already binds Super+Enter and Super+Shift+Enter to the default terminal and browser.
local keyboard = require("default.hypr.keyboard")

if o.dictation_installed and o.dictation_installed() then
  hl.unbind("ALT + Alt_R")
  if keyboard.altgr() then
    hl.unbind("ISO_Level3_Shift")
  end
  hl.unbind("ALT + SPACE")

  o.bind_hold("SUPER + R", "Start dictation (push-to-talk)", "omarchy-dictation start",
    "Stop dictation (push-to-talk)", "omarchy-dictation stop")
  o.bind("SUPER + SHIFT + R", "Toggle dictation", "omarchy-dictation toggle")
end

o.bind("SUPER + B", "Browser", { omarchy = "browser" })
o.bind("SUPER + E", "Default file manager", 'xdg-open "$HOME"')
o.bind("SUPER + N", "Obsidian", { launch = "obsidian", focus = "^obsidian$" })
o.rebind("SUPER + SHIFT + " .. keyboard.key("SLASH"), "Keybindings", { menu = "learn.keybindings" })

-- Use omalt-tab when installed, and keep Omarchy's window cycling otherwise.
local omalt_tab = os.getenv("HOME") .. "/.config/omarchy/plugins/io.github.codesmith28.omalt-tab/hypr/bindings.lua"
local omalt_tab_file = io.open(omalt_tab, "r")
if omalt_tab_file then
  omalt_tab_file:close()
  dofile(omalt_tab)
end
