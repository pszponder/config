#!/usr/bin/env bash
# Noctalia invokes this after a wallpaper change. Only unpinned Dynamic
# images need a brightness estimate. Never evaluate a path as shell code.
set -euo pipefail
image=${NOCTALIA_WALLPAPER_PATH:-}
[[ $image == "$HOME/Pictures/wallpapers/dynamic/"* && -f $image ]] || exit 0

# A favorite can specify a mode independently of its palette.
if noctalia config export merged --credentials omit | awk -v full="$image" -v short="~${image#"$HOME"}" '
	/^[[:space:]]*\[/ { matchPath = mode = 0 }
	$1 == "path" { matchPath = index($0, "\"" full "\"") || index($0, "\"" short "\"") }
	$1 == "theme_mode" { mode = 1 }
	matchPath && mode { pinned = 1 }
	END { exit !pinned }
'; then
	exit 0
fi

if command -v magick >/dev/null; then
	tool=magick
elif command -v convert >/dev/null; then
	tool=convert
else
	exit 0
fi
mode=$("$tool" -limit time 5 -limit memory 128MiB -limit disk 0 '-[0]' \
	-thumbnail 64x64 -colorspace Gray -format '%[fx:mean >= 0.5]' info: <"$image")
case $mode in
1) mode=light ;;
0) mode=dark ;;
*) exit 1 ;;
esac
# Don't let a slower decode overwrite a newer selection.
[[ $(noctalia msg wallpaper-get) == "$image" ]] || exit 0
if [[ $(noctalia msg color-scheme-get) != wallpaper\ * ]]; then
	noctalia msg color-scheme-set wallpaper m3-tonal-spot
fi
if [[ $(noctalia msg theme-mode-get) != "$mode" ]]; then
	noctalia msg theme-mode-set "$mode"
fi
