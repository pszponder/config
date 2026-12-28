#!/usr/bin/env bash
set -euo pipefail

if ! command -v omarchy >/dev/null; then
	printf 'Omarchy must be installed to run this bootstrap.\n' >&2
	exit 1
fi

current="$HOME/.local/state/omarchy/current"
wallpaper="$current/theme/backgrounds/1-totoro.webp"

if [[ $(omarchy theme current) != Catppuccin ]]; then
	OMARCHY_THEME_SKIP_BACKGROUND=1 omarchy theme set catppuccin
fi

if [[ ! -f $wallpaper ]]; then
	printf 'Catppuccin wallpaper is missing: %s\n' "$wallpaper" >&2
	exit 1
fi
if [[ ! "$current/background" -ef $wallpaper ]]; then
	omarchy theme bg set "$wallpaper"
fi
