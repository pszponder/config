#!/bin/sh
set -eu

# Leave other palettes and wallpaper-derived schemes alone.
[ "$(noctalia msg config-get theme.source)" = "'builtin'" ] || exit 0
[ "$(noctalia msg config-get theme.builtin)" = "'Catppuccin'" ] || exit 0

case "$(noctalia msg theme-mode-get)" in
light) flavor=latte ;;
dark) flavor=mocha ;;
*) exit 0 ;;
esac

exec noctalia msg wallpaper-set "$HOME/Pictures/wallpapers/catppuccin-$flavor.png"
