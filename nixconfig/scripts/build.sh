#!/usr/bin/env bash
# Interactive builds only. Installers parsing stdout call nix directly.
set -euo pipefail
target=$1
shift
if command -v rom >/dev/null 2>&1; then
	exec rom build "$target" -- "$@"
fi
exec nix build -L "$target" "$@"
