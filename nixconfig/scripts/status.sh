#!/usr/bin/env bash
set -eu
profile=/nix/var/nix/profiles/system
if [[ ! -e /run/current-system || ! -L $profile ]]; then
	echo "Run this command on an installed NixOS host." >&2
	exit 1
fi

# A temporary activation may not have a retained generation.
show_system() {
	local label=$1 path=$2 link generation
	printf '%s: %s\n' "$label" "$(readlink -f "$path")"
	for link in "$profile"-*-link; do
		[[ $link -ef $path ]] || continue
		generation=${link#"$profile"-}
		printf '  Generation %s\n' "${generation%-link}"
	done
}
show_system Active /run/current-system
show_system Booted /run/booted-system
printf 'System profile: %s\n' "$(readlink "$profile")"
echo "Failed services"
systemctl --failed --type=service --no-pager
