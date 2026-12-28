#!/usr/bin/env bash
# Merge package policies into Gecko's higher-priority system files.
# Only the final file installation needs root privileges.
set -euo pipefail
here=$(dirname -- "$(realpath -- "${BASH_SOURCE[0]}")")
shared="$here/../../nixconfig/modules/browsers"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

render() {
	local browser=$1 distribution=$2 system="/etc/$1/policies/policies.json"
	local -a inputs=()
	for file in "$distribution/policies.json" "$system"; do
		[[ -f $file ]] || continue
		jq -es 'length == 1 and (.[0].policies | type == "object")' "$file" >/dev/null
		inputs+=("$file")
	done
	jq -es --arg browser "$browser" --slurpfile shared "$shared/firefox-policies.json" \
		--slurpfile engines "$shared/search-engines.json" -f "$here/browser-policies.jq" \
		"${inputs[@]}" </dev/null >"$tmp/$browser.json"
}

zen=/opt/zen-browser-bin/distribution
[[ -d $zen ]] || zen=/opt/zen-browser/distribution
render firefox /usr/lib/firefox/distribution
render zen "$zen"

elevate=(sudo)
[[ -t 0 ]] || elevate=(pkexec)
for browser in firefox zen; do
	target="/etc/$browser/policies/policies.json"
	if ! cmp -s "$tmp/$browser.json" "$target"; then
		"${elevate[@]}" /usr/bin/install -D -b -m 0644 "$tmp/$browser.json" "$target"
	fi
done
