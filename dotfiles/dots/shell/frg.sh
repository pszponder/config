#!/bin/sh

case "${1-}" in
--help | '')
	printf '%s\n' 'Usage: frg PATTERN' \
		'Search file contents with ripgrep and open a selected match in Neovim.'
	[ "${1-}" = --help ]
	exit "$?"
	;;
esac
if [ "$#" -ne 1 ]; then
	printf '%s\n' 'Usage: frg PATTERN (quote patterns containing spaces)' >&2
	exit 2
fi

# Use a tab separator so colons in filenames and match text stay intact.
tab=$(printf '\t')
rg --no-config --no-heading --color=always --line-number --with-filename \
	--field-match-separator "$tab" -- "$1" . |
	fzf --ansi --no-multi --delimiter="$tab" --with-shell='sh -c' \
		--preview 'bat --style=numbers --color=always --highlight-line {2} -- {1}' \
		--preview-window 'right,60%,+{2}/2' \
		--bind 'enter:become(nvim +{2} -- {1})'
