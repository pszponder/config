#!/usr/bin/env bash
# Clone the dotfiles checkout and start machine setup.
# Requires Git and a writable home directory.
set -euo pipefail

# Clone the dotfiles repository into the standard checkout directory.
# $1 Path to the new checkout.
clone_dotfiles() {
	if ((EUID == 0)); then
		echo "Run dotfile setup as your regular user." >&2
		return 1
	fi
	local checkout=$1

	mkdir -p -- "$(dirname -- "$checkout")"
	git clone https://github.com/pszponder/config.git "$checkout"
}

# Restore terminal input for piped installs, then clone, trust, and bootstrap.
# $@ Arguments forwarded to bootstrap.sh.
main() {
	local checkout="$HOME/repos/github/pszponder/config"

	# A piped script reads its source from stdin. Setup prompts need the terminal.
	if [[ -z ${BASH_SOURCE[1]:-} ]] && ! { exec </dev/tty; } 2>/dev/null; then
		printf 'Run piped setup from an interactive terminal.\n' >&2
		return 1
	fi

	if [[ ! -e $checkout ]]; then
		clone_dotfiles "$checkout"
	elif [[ ! -d $checkout/.git || ! -f $checkout/dotfiles/bootstrap.sh ]]; then
		printf "Unexpected checkout at %s\n" "$checkout" >&2
		return 1
	fi
	cd -- "$checkout/dotfiles"
	if command -v mise >/dev/null; then
		mise trust
	fi
	exec ./bootstrap.sh "$@"
}

main "$@"
