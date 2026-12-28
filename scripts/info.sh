#!/usr/bin/env bash
set -eu
printf 'Host: %s\nArchitecture: %s\n' "$(uname -n)" "$(uname -m)"
# shellcheck source=/dev/null
source /etc/os-release
printf 'OS: %s\nCheckout: %s\n' "$PRETTY_NAME" "$PWD"
bash dotfiles/scripts/profile.sh
for tool in bash git just mise nix devenv; do
	if command -v "$tool" >/dev/null && version=$("$tool" --version 2>/dev/null); then
		printf '%s: %s\n' "$tool" "${version%%$'\n'*}"
	else
		printf '%s: unavailable\n' "$tool"
	fi
done
