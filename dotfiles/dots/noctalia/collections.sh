#!/usr/bin/env bash
# The plugin caches its catalog in memory. Merge on disk before startup,
# and consult the current directories on each cycle without restarting it.
set -euo pipefail
umask 077
root=$HOME/Pictures/wallpapers
data=${XDG_STATE_HOME:-"$HOME/.local/state"}/noctalia/plugins/data/theblackdon/theme-switcher
store=$data/themes.json
config=${XDG_CONFIG_HOME:-"$HOME/.config"}/noctalia
[[ -d $root && -f $store && ! -L $store ]] || exit 0
if ! jq_bin=$(command -v jq); then
	jq_bin=$(mise which jq)
fi

# Use a NUL-delimited stream so spaces and quotes in names survive.
list_images() {
	local image
	shopt -s nullglob nocaseglob
	for image in "$root"/*/*.{png,jpg,jpeg,webp}; do
		[[ -f $image ]] && printf '%s\0' "$image"
	done
	return 0
}

case ${1:-} in
sync)
	tmp=$(mktemp "$data/.catalog.XXXXXX")
	trap 'rm -f -- "$tmp"' EXIT
	list_images | "$jq_bin" -Rse --slurpfile catalog "$store" --arg root "$root" \
		--arg action sync --arg current "" -f "$config/collections.jq" >"$tmp"
	# shellcheck disable=SC2016 # $new is a jq variable.
	if ! "$jq_bin" -e --slurpfile new "$tmp" '. == $new[0]' "$store" >/dev/null; then
		cp -- "$store" "$data/themes.before-sync.json"
		mv -- "$tmp" "$store"
	fi
	;;
next)
	current=$(noctalia msg wallpaper-get)
	next=$(list_images | "$jq_bin" -Rsr --slurpfile catalog "$store" --arg root "$root" \
		--arg action next --arg current "$current" -f "$config/collections.jq")
	if [[ -n $next && -f $next ]]; then
		exec noctalia msg wallpaper-set "$next"
	fi
	exec noctalia msg plugin theblackdon/theme-switcher:wallpaper-ipc all next
	;;
*)
	echo 'Usage: collections.sh sync|next' >&2
	exit 2
	;;
esac
