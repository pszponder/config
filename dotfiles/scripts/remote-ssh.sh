#!/usr/bin/env bash
# Switch this checkout's GitHub origin from HTTP(S) to SSH.

set -euo pipefail

# @description Convert a GitHub HTTP(S) origin to its SSH URL or keep an existing GitHub SSH origin.
# @arg $1 string Current origin URL from the local Git configuration.
switch_origin() {
	local url=$1

	case "$url" in
	git@github.com:* | ssh://git@github.com/*)
		echo "origin already uses SSH"
		return 0
		;;
	esac
	if [[ $url =~ ^https?://github\.com/([[:alnum:]_.-]+/[[:alnum:]_.-]+)/?$ ]]; then
		git remote set-url origin "git@github.com:${BASH_REMATCH[1]}"
	else
		echo "Expected a GitHub HTTP(S) origin." >&2
		return 1
	fi
}

# @description Read the configured origin URL and apply the GitHub SSH conversion.
main() {
	local url

	# Read the stored URL so global insteadOf rules cannot change its meaning.
	url=$(git config --local --get remote.origin.url)
	switch_origin "$url"
}

main "$@"
