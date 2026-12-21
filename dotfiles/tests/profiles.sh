#!/usr/bin/env bash
# Exercise the real mise resolver without installing packages or changing HOME.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
trap 'cat "$tmp/log" >&2' ERR
cp -R "$root" "$tmp/dotfiles"
cd "$tmp/dotfiles"
# Simulate both operating systems, even when run on a configured workstation.
sed -i "s|/etc/NIXOS|$tmp/NIXOS|g; s|/etc/dotfiles|$tmp/etc/dotfiles|g" dots/mise/miserc.toml

run_profile() {
	env -i PATH="$PATH" HOME="$home" XDG_CONFIG_HOME="$config" \
		MISE_TRUSTED_CONFIG_PATHS="$tmp/dotfiles" MISE_OFFLINE=1 "$@" >"$tmp/log" 2>&1
}

themes=.local/state/noctalia/plugins/data/theblackdon/theme-switcher/themes.json
home=$tmp/server
config=$home/.config
mkdir "$home"
if run_profile ./bootstrap.sh --role server --desktop noctalia; then
	exit 1
fi
run_profile ./bootstrap.sh --role workstation --desktop noctalia --dry-run --only dotfiles,final-hook
grep -q bootstrap-fonts.sh "$tmp/log"
[[ ! -e $config/dotfiles && ! -e $config/noctalia ]]
run_profile ./bootstrap.sh --only dotfiles,final-hook
[[ -L $config/git/config && ! -e $config/ghostty && ! -e $config/Code ]]
[[ ! -e $home/$themes && ! -e $config/noctalia && ! -e $config/umbriel && ! -e $home/Pictures ]]
[[ ! -e $home/.local/bin/browser && ! -e $home/.local/bin/files && ! -e $home/.local/bin/terminal ]]
cmp dots/atuin/themes/catppuccin-mocha-teal.toml "$config/atuin/themes/noctalia.toml"
cmp dots/btop/themes/catppuccin_mocha.theme "$config/btop/themes/noctalia.theme"
run_profile mise config ls
grep -q config.linux.toml "$tmp/log"

home=$tmp/desktop
config=$home/.config
mkdir "$home"
run_profile ./bootstrap.sh --role workstation --only dotfiles
[[ -f $config/ghostty/config.ghostty && -f $config/Code/User/settings.json ]]
[[ ! -e $home/$themes && ! -e $config/noctalia && ! -e $config/umbriel && ! -e $home/Pictures ]]
if grep -qi noctalia "$config/ghostty/config.ghostty" "$config/Code/User/settings.json"; then
	exit 1
fi
run_profile mise config ls
grep -q config.workstation.toml "$tmp/log"
# A prior catalog can have user edits and the old Pictures links.
mkdir -p "$(dirname "$home/$themes")"
cat >"$home/$themes" <<EOF
{"version":1,"lastAppliedId":"mine","themes":[
  {"id":"mine","title":"Custom"},
  {"id":"catppuccin-latte","title":"Keep me","wallpapers":["$home/Pictures/catppuccin-latte.png"]}
]}
EOF
run_profile ./bootstrap.sh --role workstation --desktop noctalia --only dotfiles
jq -e --arg path "$home/Pictures/wallpapers/catppuccin-latte.png" '
  .lastAppliedId == "mine" and (.themes | length) == 8 and
  .themes[1].title == "Keep me" and .themes[1].wallpapers == [$path]
' "$home/$themes" >/dev/null
run_profile mise config ls
grep -q config.noctalia.toml "$tmp/log"
grep -q config.linux.toml "$tmp/log"
grep -q NoctaliaTheme "$config/Code/User/settings.json"

home=$tmp/nixos
config=$home/.config
mkdir -p "$home" "$tmp/etc/dotfiles"
touch "$tmp/NIXOS" "$tmp/etc/dotfiles/workstation" "$tmp/etc/dotfiles/noctalia"
run_profile ./bootstrap.sh --only dotfiles,final-hook
[[ -L $config/noctalia/config.toml && -L $config/umbriel/config.toml ]]
[[ -L $home/Pictures/wallpapers/catppuccin-mocha.png && -L $home/.local/bin/files ]]
grep -q 'theme = noctalia' "$config/ghostty/config.ghostty"
grep -q NoctaliaTheme "$config/Code/User/settings.json"
run_profile mise config ls
grep -q config.nixos.toml "$tmp/log"
[[ -s $config/noctalia/dynamic.png ]]
jq -e --arg preview "$config/noctalia/dynamic.png" '.themes[-1].screenshotPath == $preview and
  (.themes | length) == 7 and .themes[-1].source == "wallpaper" and
  .themes[-1].wallpaperScheme == "m3-tonal-spot" and (.themes[-1].wallpapers | length) >= 6' "$home/$themes" >/dev/null
while IFS= read -r image; do
	[[ -s $image ]]
done < <(jq -r '.themes[].wallpapers[]' "$home/$themes")
# Each Dynamic path needs a mode as well as a generator. The plugin only
# sets the wallpaper when cycling, so missing modes keep the global setting.
while IFS= read -r image; do
	case ${image##*/} in
	*-latte.png | *-light.jpeg | *-day.jpeg) mode=light ;;
	*-mocha.png | *-dark.jpeg | *-night.jpeg) mode=dark ;;
	*) continue ;;
	esac
	awk -v path="~${image#"$home"}" -v mode="$mode" '
		/^\[/ { active = 0 }
		$1 == "path" && $3 == "\"" path "\"" { active = 1 }
		active && $1 == "theme_mode" && $3 == "\"" mode "\"" { matched++ }
		active && $1 == "palette_source" && $3 == "\"wallpaper\"" { generated++ }
		active && $1 == "wallpaper_scheme" && $3 == "\"m3-tonal-spot\"" { tonal++ }
		END { exit !(matched == 1 && generated == 1 && tonal == 1) }
	' "$config/noctalia/config.toml"
done < <(jq -r '.themes[] | select(.id == "dynamic") | .wallpapers[]' "$home/$themes")
# Removed themes must stay removed on later applies.
jq 'del(.themes[1])' "$home/$themes" >"$tmp/edited.json"
cp "$tmp/edited.json" "$home/$themes"
[[ ! -L $config/btop/themes/noctalia.theme && ! -L $config/atuin/themes/noctalia.toml ]]
echo generated >"$config/btop/themes/noctalia.theme"
echo generated >"$config/atuin/themes/noctalia.toml"
run_profile mise dot apply
cmp "$tmp/edited.json" "$home/$themes"
grep -qx generated "$config/btop/themes/noctalia.theme"
grep -qx generated "$config/atuin/themes/noctalia.toml"
# Upgrade the prior catalog without changing its active wallpaper or restoring deletions.
mv "$home/${themes%/*}/.dotfiles-v2" "$home/${themes%/*}/.dotfiles-v1"
jq '.themes[-1].screenshotPath = ""' "$tmp/edited.json" >"$home/$themes"
run_profile bash "$config/noctalia/seed-themes.sh"
cmp "$tmp/edited.json" "$home/$themes"
# Both profiles consume the same repo folders, with host-specific paths.
mkdir -p dots/wallpapers/{dynamic,gruvbox-dark}
cp dots/wallpapers/tokyo-day.jpeg "dots/wallpapers/dynamic/Shared day.JPEG"
cp dots/wallpapers/tokyo-night.jpeg "dots/wallpapers/gruvbox-dark/Shared night.jpeg"
for machine in desktop nixos; do
	home=$tmp/$machine
	config=$home/.config
	run_profile mise dot apply
	run_profile bash "$config/noctalia/collections.sh" sync
	jq -e --arg walls "$home/Pictures/wallpapers" '
		([.themes[] | select(.id == "dynamic").wallpapers[] | select(. == ($walls + "/dynamic/Shared day.JPEG"))] | length) == 1 and
		any(.themes[]; .id == "gruvbox-dark" and .wallpapers[-1] == ($walls + "/gruvbox-dark/Shared night.jpeg"))
	' "$home/$themes" >/dev/null
	[[ -s $home/Pictures/wallpapers/dynamic/Shared\ day.JPEG ]]
done
jq -e '.lastAppliedId == "mine"' "$tmp/desktop/$themes" >/dev/null
jq -e 'all(.themes[]; .id != "catppuccin-latte")' "$home/$themes" >/dev/null

# Use a fake IPC endpoint to test rapid wallpaper changes and brightness.
mkdir "$tmp/bin"
cat >"$tmp/bin/noctalia" <<'EOF'
#!/usr/bin/env bash
case "$1 $2" in
"config export") cat "$XDG_CONFIG_HOME/noctalia/config.toml" ;;
"msg wallpaper-get") echo "$current" ;;
"msg color-scheme-get") echo "wallpaper m3-tonal-spot" ;;
"msg theme-mode-get") echo "$MOCK_MODE" ;;
"msg theme-mode-set" | "msg wallpaper-set") echo "$3" ;;
*) exit 2 ;;
esac
EOF
chmod +x "$tmp/bin/noctalia"
walls=$home/Pictures/wallpapers/dynamic
img="$walls/a new file.jpeg"
cp dots/wallpapers/gruvbox-light.jpeg "$img"
run_profile env PATH="$tmp/bin:$PATH" current="$walls/Shared day.JPEG" "$home/.local/bin/theme-collection" next
grep -Fxq "$img" "$tmp/log"
if command -v magick >/dev/null || command -v convert >/dev/null; then
	check_mode() {
		run_profile env PATH="$tmp/bin:$PATH" NOCTALIA_WALLPAPER_PATH="$1" current="$2" MOCK_MODE="$3" bash "$config/noctalia/wallpaper-mode.sh"
	}
	check_mode "$img" "$img" dark
	grep -qx light "$tmp/log"
	check_mode "$img" "$walls/tokyo-day.jpeg" dark
	[[ ! -s $tmp/log ]]
	cp dots/wallpapers/gruvbox-dark.jpeg "$img"
	check_mode "$img" "$img" light
	grep -qx dark "$tmp/log"
	check_mode "$walls/tokyo-day.jpeg" "$walls/tokyo-day.jpeg" dark
	[[ ! -s $tmp/log ]]
fi
run_profile ./bootstrap.sh --role server --only dotfiles
run_profile mise config ls
if grep -Eq 'config\.(workstation|noctalia)\.toml' "$tmp/log"; then
	exit 1
fi
echo "Dotfile profile tests passed"
