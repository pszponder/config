#!/bin/sh
# Match the Noctalia wallpaper to the active light or dark theme.
# Requires the running shell and the profile's wallpaper links.
set -eu

main() {
	case "$(noctalia msg theme-mode-get)" in
	light) flavor=latte ;;
	dark) flavor=mocha ;;
	*) exit 0 ;;
	esac

	exec noctalia msg wallpaper-set "$HOME/Pictures/wallpapers/catppuccin-$flavor.png"
}

main "$@"
