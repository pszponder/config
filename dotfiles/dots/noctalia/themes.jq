# Noctalia favorites carry the light/dark setting. Theme Switcher v0.2.1
# selects a palette and a zero-based wallpaper index.
def preset($image; $title; $palette):
  {id: ($image | split(".")[0]), title: $title, source: "builtin",
   palette: $palette, wallpaperScheme: "m3-tonal-spot", screenshotPath: "",
   wallpaperIndex: 0, wallpapers: [$walls + "/" + $image]};

[
  preset("catppuccin-mocha.png"; "Catppuccin Mocha"; "Catppuccin"),
  preset("catppuccin-latte.png"; "Catppuccin Latte"; "Catppuccin"),
  preset("gruvbox-dark.jpeg"; "Gruvbox Dark"; "Gruvbox"),
  preset("gruvbox-light.jpeg"; "Gruvbox Light"; "Gruvbox"),
  preset("tokyo-night.jpeg"; "Tokyo Night"; "Tokyo-Night"),
  preset("tokyo-day.jpeg"; "Tokyo Day"; "Tokyo-Night")
] as $curated |
($curated + [{
  id: "dynamic", title: "Dynamic", source: "wallpaper", palette: "",
  wallpaperScheme: "m3-tonal-spot", screenshotPath: $preview, wallpaperIndex: 0,
  wallpapers: [$curated[].wallpapers[0] | $walls + "/dynamic/" + (split("/") | last)]
}]) as $defaults |
if $input == "/dev/null" then
  {version: 1, lastAppliedId: "catppuccin-mocha", themes: []}
elif length == 1 and .[0].version == 1 and (.[0].themes | type) == "array" then
  .[0]
else
  error("Unrecognized Theme Switcher data in " + $input)
end |
# Only fill an empty preview. A user-selected screenshot takes precedence.
(.themes[] | select(.id == "dynamic" and .source == "wallpaper"
  and (.screenshotPath // "") == "")).screenshotPath = $preview |
if $upgrade then . else
# Migrate the original Pictures links only for the two known Catppuccin presets.
.themes |= map(
  if .id == "catppuccin-mocha" or .id == "catppuccin-latte" then
    (.id + ".png") as $file |
    .wallpapers |= map(if . == ($home + "/Pictures/" + $file) then $walls + "/" + $file else . end)
  else . end
) |
(.themes | map(.id)) as $saved |
.themes += [$defaults[] | select(.id as $id | $saved | index($id) == null)]
end
