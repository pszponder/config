# Each immediate subdirectory of the wallpaper root belongs to the theme
# with the same ID. Leave entries outside those directories under UI control.
def reconcile($images):
  ($root + "/" + .id + "/") as $dir |
  ($images | map(select(startswith($dir)))) as $files |
  # Keep manually selected wallpapers outside the managed folder.
  (.wallpapers // []) as $old |
  ($old[.wallpaperIndex // 0]) as $active |
  ($old | map(select((startswith($dir) | not) or
    (test("[.](png|jpe?g|webp)$"; "i") | not) or IN($files[])))) as $kept |
  ($kept + ($files - $old)) as $new |
  if $new == $old then .
  else .wallpapers = $new | .wallpaperIndex = ($new | index($active) // 0) end;

split("\u0000") | map(select(length > 0)) | sort as $images |
if ($catalog | length) != 1 or $catalog[0].version != 1 or ($catalog[0].themes | type) != "array"
then error("Unrecognized Theme Switcher catalog") else $catalog[0] end |
if $action == "sync" then
  .themes |= map(reconcile($images))
else
  .lastAppliedId as $last |
  (if ($current | startswith($root + "/dynamic/")) then "dynamic" else $last end) as $id |
  .themes[] | select(.id == $id) |
  . as $saved | reconcile($images) |
  # Let the plugin remember its own index unless the directory has changed
  # or the current wallpaper was selected outside the plugin.
  if (.wallpapers | length) > 0 and
     ($id != $last or .wallpapers != $saved.wallpapers or .wallpapers[.wallpaperIndex] != $current)
  then .wallpapers[((.wallpapers | index($current) // -1) + 1) % (.wallpapers | length)]
  else empty end
end
