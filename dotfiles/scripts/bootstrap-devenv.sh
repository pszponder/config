#!/usr/bin/env bash
# Install the tools for this checkout's development environment on non-NixOS hosts.
# Run as the account that will use the development shell.
set -euo pipefail

# Append standard Nix profile directories to PATH for non-login shells.
add_nix_profiles_to_path() {
	local profile_bin=${XDG_STATE_HOME:-"$HOME/.local/state"}/nix/profiles/profile/bin
	export PATH="$PATH:$HOME/.nix-profile/bin:$profile_bin:/nix/var/nix/profiles/default/bin"
}

# Install Nix with flakes enabled if nix is unavailable on PATH.
ensure_nix() {
	if ! command -v nix >/dev/null; then
		curl -fsSL --proto '=https' https://channels.nixos.org/nix-latest/nix-installer |
			sh -s -- install --enable-flakes
	fi
}

# Install devenv in the user's Nix profile if devenv is unavailable on PATH.
ensure_devenv() {
	if ! command -v devenv >/dev/null; then
		# Pin the package source so registry updates cannot change the build.
		nix --extra-experimental-features 'nix-command flakes' profile add \
			github:NixOS/nixpkgs/1e69be93f90631933f1b6cb823bc985c152d2575#devenv
	fi
}

# Load the current checkout's environment to install Git hooks, then allow auto-activation.
configure_devenv() {
	devenv shell -- true
	devenv allow
}

# Install and configure the repository development environment on non-NixOS hosts.
main() {
	[[ ! -e /etc/NIXOS ]] || return 0

	cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.."
	add_nix_profiles_to_path
	ensure_nix
	ensure_devenv
	configure_devenv
}

main "$@"
