#!/usr/bin/env bash
# Seed the cards once. Later runs synchronize only directory membership.
set -euo pipefail
umask 077
data=${XDG_STATE_HOME:-"$HOME/.local/state"}/noctalia/plugins/data/theblackdon/theme-switcher
store=$data/themes.json
marker=$data/.dotfiles-v2
preview=${XDG_CONFIG_HOME:-"$HOME/.config"}/noctalia/dynamic.png
walls=$HOME/Pictures/wallpapers
# On a fresh Linux install mise installs jq after applying the dotfiles.
if ! jq_bin=$(command -v jq) && ! jq_bin=$(mise which jq 2>/dev/null); then
	if [[ ${1:-} == dotfiles ]]; then
		echo "Deferring Theme Switcher setup until jq is installed." >&2
		exit 0
	fi
	echo "Theme Switcher setup requires jq." >&2
	exit 1
fi

if [[ -f $marker && -f $store ]]; then
	exec bash "$(dirname "$0")/collections.sh" sync
fi

mkdir -p "$data"
tmp=$(mktemp "$data/.themes.XXXXXX")
trap 'rm -f -- "$tmp"' EXIT
input=/dev/null
if [[ -e $store || -L $store ]]; then
	[[ -f $store && ! -L $store ]] || {
		echo "Expected a regular file at $store" >&2
		exit 1
	}
	input=$store
fi
# A v1 upgrade must not restore a deleted card or wallpaper.
upgrade=false
if [[ -f $data/.dotfiles-v1 && -f $store ]]; then
	upgrade=true
fi
"$jq_bin" -es --arg walls "$walls" --arg home "$HOME" --arg input "$input" \
	--arg preview "$preview" --argjson upgrade "$upgrade" \
	-f "$(dirname "$0")/themes.jq" "$input" >"$tmp"

if [[ $upgrade == false ]]; then
	# Separate paths let the same image have both a curated palette and a
	# wallpaper-generated palette with the same light/dark mode.
	mkdir -p "$walls/dynamic"
	for image in catppuccin-{mocha,latte}.png gruvbox-{dark,light}.jpeg tokyo-{night,day}.jpeg; do
		if [[ ! -e $walls/dynamic/$image && ! -L $walls/dynamic/$image ]]; then
			cp -- "$walls/$image" "$walls/dynamic/$image"
		fi
	done
fi

if [[ -f $store ]]; then
	backup=$(mktemp "$data/themes.before-dotfiles.XXXXXX")
	cp -- "$store" "$backup"
fi
mv -- "$tmp" "$store"
touch "$marker"
exec bash "$(dirname "$0")/collections.sh" sync
