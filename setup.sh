#!/usr/bin/env bash
# Dispatch the NixOS USB installer or first-boot user setup.
# Run install as root and dots as the regular account.
set -euo pipefail

main() {
	cd "$(dirname "$0")"
	case "${1:-}" in
	install)
		shift
		exec bash nixconfig/install.sh "$@"
		;;
	dots)
		if ((EUID == 0)) || mountpoint -q /iso; then
			echo "Run setup.sh dots as your regular user after booting the installed system." >&2
			exit 1
		fi
		cd dotfiles
		shift
		exec ./bootstrap.sh "$@"
		;;
	*)
		echo "Usage: sudo bash setup.sh install (minimal NixOS USB) or bash setup.sh dots (first boot)" >&2
		exit 2
		;;
	esac
}

main "$@"
