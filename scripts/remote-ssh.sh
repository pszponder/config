#!/usr/bin/env bash
# Switch this checkout's GitHub origin from HTTP(S) to SSH.
# Requires Git and a configured GitHub SSH key for subsequent fetches.

set -euo pipefail

main() {
	# Read the stored URL so Git's insteadOf rules do not affect the conversion.
	if ! url=$(git config --local --get remote.origin.url); then
		echo "No local origin URL is configured." >&2
		exit 1
	fi

	case "$url" in
	git@github.com:* | ssh://git@github.com/*)
		echo "origin already uses SSH"
		exit 0
		;;
	esac

	if [[ $url =~ ^https?://github\.com/([[:alnum:]_.-]+/[[:alnum:]_.-]+)/?$ ]]; then
		ssh_url="git@github.com:${BASH_REMATCH[1]}"
		git remote set-url origin "$ssh_url"
		echo "origin now uses $ssh_url"
	else
		echo "Expected a GitHub HTTP(S) origin." >&2
		exit 1
	fi
}

main "$@"
