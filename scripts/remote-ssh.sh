#!/usr/bin/env bash
# Switch this checkout's GitHub origin from HTTP(S) to SSH.

set -euo pipefail

# Read the stored URL so global insteadOf rules cannot change its meaning.
url=$(git config --local --get remote.origin.url)
case "$url" in
git@github.com:* | ssh://git@github.com/*)
	echo "origin already uses SSH"
	exit 0
	;;
esac
if [[ $url =~ ^https?://github\.com/([[:alnum:]_.-]+/[[:alnum:]_.-]+)/?$ ]]; then
	git remote set-url origin "git@github.com:${BASH_REMATCH[1]}"
else
	echo "Expected a GitHub HTTP(S) origin." >&2
	exit 1
fi
