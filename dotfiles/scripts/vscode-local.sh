#!/usr/bin/env bash
# Retire the old checkout link before mise prunes inactive dotfiles.
set -euo pipefail
scripts=$(dirname -- "$(realpath -- "${BASH_SOURCE[0]}")")
user_dir="${XDG_CONFIG_HOME:-$HOME/.config}/Code/User"
keys="$user_dir/keybindings.json"
if [[ -L $keys && $keys -ef $scripts/../dots/Code/User/keybindings.json ]]; then
	tmp=$(mktemp "$user_dir/.keybindings.XXXXXX")
	trap 'rm -f -- "$tmp"' EXIT
	cp -- "$keys" "$tmp"
	mv -fT "$tmp" "$keys"
fi

# shellcheck source=/dev/null
source "$scripts/profile.sh"
case $(resolve_profile "${XDG_CONFIG_HOME:-$HOME/.config}") in
omarchy) python3 "$scripts/vscode-local.py" ;;
workstation | noctalia)
	# The standalone theme setter only runs for an existing editor directory.
	mkdir -p "$user_dir"
	;;
esac
