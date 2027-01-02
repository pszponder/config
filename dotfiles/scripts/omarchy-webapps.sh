#!/usr/bin/env bash
set -euo pipefail

scripts=$(dirname -- "$(realpath -- "${BASH_SOURCE[0]}")")
manifest="$scripts/../dots/omarchy/webapps.json"
launchers="$HOME/.local/share/applications"

usage() {
	printf 'Usage: just dots omarchy webapps sync|add NAME URL [ICON]|remove NAME\n' >&2
	exit 2
}

validate_name() {
	if [[ -z $1 || $1 == */* || $1 == . || $1 == .. || $1 =~ [[:cntrl:]] ]]; then
		printf 'Invalid web app name: %q\n' "$1" >&2
		exit 2
	fi
}

edit_manifest() {
	local staged
	# Lock the directory so concurrent edits use the latest manifest after rename.
	exec 9<"${manifest%/*}"
	flock -x 9
	staged=$(mktemp "${manifest%/*}/.webapps.XXXXXX")
	trap 'rm -f -- "$staged"' EXIT
	jq "$@" "$manifest" >"$staged"
	chmod --reference="$manifest" "$staged"
	mv -f -- "$staged" "$manifest"
	trap - EXIT
}

sync_webapps() {
	local config names name app url icon launcher escaped
	config=$(cat -- "$manifest")
	names=$(jq -r 'keys_unsorted[]' <<<"$config")
	[[ -n $names ]] || return 0
	while IFS= read -r name; do
		validate_name "$name"
		app=$(jq -c --arg name "$name" '.[$name]' <<<"$config")
		url=$(jq -er '.url' <<<"$app")
		launcher="$launchers/$name.desktop"
		if [[ $(jq -r '.remove // false' <<<"$app") == true ]]; then
			# Match the launcher Omarchy generated for this URL, including older
			# unquoted launchers, before touching a file with the same name.
			# shellcheck disable=SC2016
			escaped=$(printf '%s' "$url" |
				sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' -e 's/`/\\`/g' -e 's/\$/\\$/g' -e 's/%/%%/g' -e 's/\\/\\\\/g')
			if [[ -f $launcher && ! -L $launcher ]] &&
				grep -Fxq -e "Exec=omarchy-launch-webapp \"$escaped\"" -e "Exec=omarchy-launch-webapp $url" "$launcher"; then
				rm -- "$launcher"
				update-desktop-database "$launchers" &>/dev/null || true
			fi
		elif [[ ! -e $launcher && ! -L $launcher ]]; then
			icon=$(jq -r '.icon // ""' <<<"$app")
			omarchy webapp install "$name" "$url" "$icon"
		fi
	done <<<"$names"
}

case ${1:-} in
sync)
	(($# == 1)) || usage
	sync_webapps
	;;
add)
	(($# == 3 || $# == 4)) || usage
	validate_name "$2"
	if [[ ! $3 =~ ^https?://[^[:space:]]+$ ]]; then
		printf 'Use a complete HTTP or HTTPS URL without whitespace.\n' >&2
		exit 2
	fi
	# shellcheck disable=SC2016
	edit_manifest --arg name "$2" --arg url "$3" --arg icon "${4:-}" \
		'.[$name] = {url: $url, icon: $icon}'
	;;
remove)
	(($# == 2)) || usage
	validate_name "$2"
	# shellcheck disable=SC2016
	edit_manifest --arg name "$2" \
		'if has($name) then .[$name].remove = true else error("Unknown web app: " + $name) end'
	;;
*) usage ;;
esac
