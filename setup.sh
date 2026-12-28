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

main() {
	cd "$(dirname "$0")"
	case "${1:-}" in
	install)
		shift
		exec bash nixconfig/scripts/install.sh "$@"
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
