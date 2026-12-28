#!/usr/bin/env bash
# Dispatch the NixOS USB installer or dotfiles setup on an installed system.
# Run install as root and dots as the regular account.
set -euo pipefail

usage() {
	cat <<'EOF'
Usage:
  sudo bash setup.sh install [options]   Install NixOS from the minimal USB
  bash setup.sh dots [options]           Set up user dotfiles on an installed system

Preview setup on an existing Omarchy desktop:
  bash setup.sh dots --role workstation --desktop omarchy --dry-run

Apply just the managed files with --only dotfiles.
EOF
}

# Only the piped dots entry point may obtain a checkout.
start_from_github() {
	local checkout="$HOME/repos/github/pszponder/config"
	if ! { exec </dev/tty; } 2>/dev/null; then
		echo "Run piped setup from an interactive terminal." >&2
		return 1
	fi
	if [[ ! -e $checkout ]]; then
		mkdir -p -- "$(dirname "$checkout")"
		git clone https://github.com/pszponder/config.git "$checkout"
	elif [[ ! -d $checkout/.git || ! -f $checkout/setup.sh || ! -f $checkout/dotfiles/scripts/setup.sh ]]; then
		echo "Unexpected or outdated checkout at $checkout. Review and update it first." >&2
		return 1
	fi
	exec bash "$checkout/setup.sh" dots "$@"
}

main() {
	local script=${BASH_SOURCE[1]:-}
	if [[ -n $script ]]; then
		cd -- "$(dirname -- "$script")"
	fi
	case "${1:-}" in
	install)
		shift
		if [[ -z $script ]]; then
			echo "Run setup.sh install from a reviewed Git checkout." >&2
			return 1
		fi
		exec bash nixconfig/scripts/install.sh "$@"
		;;
	dots)
		if ((EUID == 0)) || mountpoint -q /iso; then
			echo "Run setup.sh dots as your regular user after booting the installed system." >&2
			exit 1
		fi
		shift
		if [[ -z $script ]]; then
			start_from_github "$@"
		fi
		cd dotfiles
		exec bash scripts/setup.sh "$@"
		;;
	-h | --help)
		usage
		;;
	*)
		usage >&2
		exit 2
		;;
	esac
}

main "$@"
