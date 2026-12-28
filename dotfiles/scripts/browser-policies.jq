# Input documents in order: package defaults, then any existing system policy.
# The system policy replaces the distribution file in Gecko, so carry both.
if any(.[]; (.policies | type) != "object") then error("Invalid policies.json") else . end
| [.[] | .policies.SearchEngines.Add[]?] as $existing
| reduce .[] as $file ({policies: {}}; . * $file)
| ($engines[0] | map({Name: .name, Alias: .shortcut, URLTemplate: .url})) as $add
| ($shared[0] | if $browser == "zen" then
    del(.Preferences, .FirefoxHome, .UserMessaging)
  else . end) as $settings
| .policies *= ($settings * {
    DisableAppUpdate: true,
    DontCheckDefaultBrowser: true,
    Preferences: {
      "apz.overscroll.enabled": {Value: true, Status: "default"},
      "media.ffmpeg.vaapi.enabled": {Value: true, Status: "default"},
      "widget.disable-swipe-tracker": {Value: false, Status: "default"},
      "widget.wayland.fractional-scale.enabled": {Value: true, Status: "default"}
    }
  })
# Keep unmanaged engines from both files. A repeated run sees the same
# aliases in the package and system documents.
| .policies.SearchEngines.Add = (reduce $existing[] as $old ($add;
    if any(.[]; .Name == $old.Name or (.Alias and .Alias == $old.Alias))
    then . else . + [$old] end
  ))
