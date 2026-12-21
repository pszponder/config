#!/usr/bin/env bash
# Install the latest stable Nerd Fonts release for the current Linux user.
# Requires curl, jq and GNU archive and checksum tools.
set -euo pipefail

# @description Fetch the latest stable Nerd Fonts tag and validate the four archive checksums.
# @stdout Release tag on the first line, followed by one family and SHA-256 checksum per line.
fetch_release_manifest() {
	local jq_bin release

	if ! jq_bin=$(command -v jq) && ! jq_bin=$(mise which jq 2>/dev/null); then
		printf 'jq is required to install Nerd Fonts.\n' >&2
		return 1
	fi

	release=$(curl --fail --silent --show-error --location --retry 3 \
		https://api.github.com/repos/ryanoasis/nerd-fonts/releases/latest) || return
	# shellcheck disable=SC2016 # jq variables are evaluated by jq.
	"$jq_bin" -er '
	.tag_name as $version
	| if ($version | test("^v[0-9]+[.][0-9]+[.][0-9]+$")) then $version
	  else error("Unexpected Nerd Fonts release tag: " + $version) end,
	  (
		.assets | map({key: .name, value: .digest}) | from_entries
		| ("CascadiaCode", "CascadiaMono", "JetBrainsMono", "NerdFontsSymbolsOnly") as $family
		| (.[$family + ".tar.xz"] // "") as $digest
		| if ($digest | test("^sha256:[a-f0-9]{64}$")) then
			$family + " " + ($digest | ltrimstr("sha256:"))
		  else error("Missing SHA-256 digest for " + $family + " in Nerd Fonts " + $version) end
	  )
' <<<"$release"
}

# @description Download, verify, and extract each font archive before publishing the release directory.
# @arg $1 string Parent directory for user-installed fonts.
# @arg $2 string Destination directory for this release.
# @arg $3 string GitHub download URL for this release.
# @arg $4 string Newline-separated family names and SHA-256 checksums.
install_release() (
	local font_root=$1 target=$2 base_url=$3 archives=$4
	local stage family checksum archive

	mkdir -p -- "$font_root"
	stage=$(mktemp -d "$font_root/.nerd-fonts.XXXXXX")
	trap 'rm -rf -- "$stage"' EXIT
	mkdir -- "$stage/fonts"

	# Checksums from the upstream release assets.
	while read -r family checksum; do
		archive="$stage/$family.tar.xz"
		curl --fail --location --retry 3 --output "$archive" "$base_url/$family.tar.xz"
		printf '%s  %s\n' "$checksum" "$archive" | sha256sum --check --quiet
		mkdir -- "$stage/fonts/$family"
		tar -xJf "$archive" -C "$stage/fonts/$family" --no-same-owner
	done <<<"$archives"

	mv -nT -- "$stage/fonts" "$target"
)

# @description Install the latest Nerd Fonts release on non-NixOS Linux and refresh the font cache when available.
main() {
	local manifest version base_url font_root target

	if [[ $(uname -s) != Linux || -e /etc/NIXOS ]]; then
		return 0
	fi

	manifest=$(fetch_release_manifest)
	version=${manifest%%$'\n'*}
	base_url="https://github.com/ryanoasis/nerd-fonts/releases/download/$version"
	font_root="${XDG_DATA_HOME:-$HOME/.local/share}/fonts"
	target="$font_root/NerdFonts-$version"

	if [[ ! -d $target ]]; then
		install_release "$font_root" "$target" "$base_url" "${manifest#*$'\n'}"
	fi

	if command -v fc-cache >/dev/null 2>&1; then
		fc-cache "$target"
	fi
}

main "$@"
