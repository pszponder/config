#!/usr/bin/env bash
# Run install as root and dots or lab as the regular account.
set -euo pipefail

usage() {
	cat <<'EOF'
Usage:
  bash setup.sh harden [user@host] [options]  Secure SSH and firewall (see --help)
  sudo bash setup.sh install [options]   Install NixOS from the minimal USB
  bash setup.sh dots [options]           Set up user dotfiles on an installed system
  bash setup.sh lab [--dry-run]          Set up hacking-lab and workstation dotfiles on Ubuntu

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

setup_lab() {
	if (($# > 1)) || [[ $# == 1 && $1 != --dry-run ]]; then
		usage >&2
		return 2
	fi
	local ID=""
	# shellcheck source=/dev/null
	if [[ ! -r /etc/os-release ]] || ! source /etc/os-release || [[ $ID != ubuntu ]]; then
		echo "Lab setup requires Ubuntu (ID=ubuntu in /etc/os-release)." >&2
		return 1
	fi

	local repository=https://github.com/haccer/hacking-lab.git
	local dots=(dots --role workstation --desktop none --only dotfiles)
	if [[ ${1:-} == --dry-run ]]; then
		printf 'sudo apt update\nsudo apt install -y git\ngit clone %s\n(cd hacking-lab && bash setup.sh)\nbash setup.sh %s\n' "$repository" "${dots[*]}"
		return
	fi
	sudo apt update
	sudo apt install -y git
	git clone "$repository"
	(cd hacking-lab && bash setup.sh) || return
	exec bash setup.sh "${dots[@]}"
}

main() {
	local script=${BASH_SOURCE[1]:-}
	if [[ -n $script ]]; then
		cd -- "$(dirname -- "$script")"
	fi
	case "${1:-}" in
	harden)
		[[ -n $script ]] || {
			echo "Run harden from a reviewed checkout." >&2
			exit 1
		}
		shift
		if [[ -n ${1:-} && $1 != -* ]]; then exec bash scripts/provision.sh "$@"; fi
		exec bash scripts/harden.sh "$@"
		;;
	install)
		shift
		if [[ -z $script ]]; then
			echo "Run setup.sh install from a reviewed Git checkout." >&2
			return 1
		fi
		exec bash nixconfig/scripts/install.sh "$@"
		;;
	dots | lab)
		if ((EUID == 0)) || mountpoint -q /iso; then
			echo "Run setup.sh $1 as your regular user after booting the installed system." >&2
			exit 1
		fi
		if [[ $1 == lab ]]; then
			if [[ -z $script ]]; then
				echo "Run setup.sh lab from a Git checkout." >&2
				return 1
			fi
			shift
			setup_lab "$@"
			return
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
