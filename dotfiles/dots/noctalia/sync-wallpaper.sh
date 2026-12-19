#!/bin/sh
set -eu

case "$(noctalia msg theme-mode-get)" in
light) flavor=latte ;;
dark) flavor=mocha ;;
*) exit 0 ;;
esac

exec noctalia msg wallpaper-set "$HOME/Pictures/wallpapers/catppuccin-$flavor.png"
