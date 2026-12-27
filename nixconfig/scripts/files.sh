#!/usr/bin/env bash
# Include new files and skip unstaged deletions.
set -euo pipefail
git ls-files --cached --others --exclude-standard -z -- "$@" |
	while IFS= read -r -d '' path; do
		if [[ -f $path ]]; then printf '%s\0' "$path"; fi
	done
