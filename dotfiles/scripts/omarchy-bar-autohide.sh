#!/usr/bin/env bash
set -euo pipefail

id=pszponder.autohide-bar
source_dir="${OMARCHY_PATH:-/usr/share/omarchy}/shell/plugins/bar"
plugins_dir="${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/plugins"
target="$plugins_dir/$id"
patch_file="$(dirname -- "${BASH_SOURCE[0]}")/omarchy-bar-autohide.patch"

mkdir -p -- "$plugins_dir"
stage=$(mktemp -d "$plugins_dir/.autohide-bar.XXXXXX")
trap 'rm -rf -- "$stage"' EXIT

# Regenerate from the installed bar so upstream widget and layout fixes carry over.
patch --batch --forward -o "$stage/Bar.qml" "$source_dir/Bar.qml" "$patch_file"
cp -- "$source_dir/BarModel.js" "$stage/"
jq --arg id "$id" '.id = $id | .name = "Omarchy Bar with Auto-Hide" |
    .omarchy.clonedFrom = "omarchy.bar"' "$source_dir/manifest.json" >"$stage/manifest.json"
omarchy plugin validate "$stage"

mkdir -p -- "$target"
for file in BarModel.js Bar.qml manifest.json; do
	if ! cmp -s "$stage/$file" "$target/$file"; then
		mv -- "$stage/$file" "$target/$file"
	fi
done

if [[ ${1:-} == --activate ]]; then
	omarchy-shell shell rescanPlugins >/dev/null 2>&1 || true
	omarchy bar use "$id"
fi
