# Bash and Zsh load this file after mise so aliases see the active tools.
# Fish reads the same alias files with its own abbreviation parser.
# shellcheck disable=SC1091

. "${XDG_CONFIG_HOME:-$HOME/.config}/shell/aliases"
if command -v opencode2 >/dev/null; then alias oc='opencode2'; fi
if command -v eza >/dev/null; then . "${XDG_CONFIG_HOME:-$HOME/.config}/shell/aliases-eza"; fi
if command -v bat >/dev/null; then . "${XDG_CONFIG_HOME:-$HOME/.config}/shell/aliases-bat"; fi

_shell_function_help() {
	[ "$1" = "--help" ] || return 1
	printf 'Usage: %s\n%s\n' "$2" "$3"
	return 0
}

lt() {
	_shell_function_help "${1-}" 'lt [level]' \
		'List the directory tree with Git status. The default depth is 2.' && return 0

	local level=${1:-2} # default to 2 if no argument is passed
	eza --tree --level="$level" --long --no-user --no-permissions --no-filesize --icons=always --git
}

lta() {
	_shell_function_help "${1-}" 'lta [level]' \
		'List the directory tree with Git status, including hidden files. The default depth is 2.' && return 0

	local level=${1:-2} # default to 2 if no argument is passed
	eza --tree --level="$level" --long --no-user --no-permissions --no-filesize --icons=always --git --all
}

ff() {
	_shell_function_help "${1-}" 'ff [query ...]' \
		'Search with fzf and preview the selected file with bat.' && return 0

	local query="$*"
	fzf --query="$query" --preview 'bat --style=numbers --color=always {}'
}

# Pick a file with fzf and open it in Neovim.
fedit() {
	_shell_function_help "${1-}" 'fedit' \
		'Pick a file with fzf and open it in Neovim.' && return 0

	local file
	file=$(fzf --no-multi) || return
	nvim -- "$file"
}

# Search files under the home directory and print the selected path.
fhome() {
	_shell_function_help "${1-}" 'fhome' \
		'Pick a file under your home directory and print its path.' && return 0

	find "$HOME" -type f -print 2>/dev/null | fzf --no-multi
}

# Pick a directory under the current directory and switch to it.
fcd() {
	_shell_function_help "${1-}" 'fcd' \
		'Pick a directory under the current directory and switch to it.' && return 0

	local directory
	directory=$(find . -type d -print 2>/dev/null | fzf --no-multi) || return
	cd -- "$directory" || return
}

gwt() {
	local directory
	directory=$(git wts) || return
	[ -n "$directory" ] || return 1
	cd -- "$directory" || return
}

# Pick a file with fzf and open it with the default desktop app.
fopen() {
	_shell_function_help "${1-}" 'fopen' \
		'Pick a file and open it with the default desktop app.' && return 0

	local file
	file=$(fzf --no-multi) || return
	case "$file" in
	/*) ;;
	*) file="./$file" ;;
	esac
	xdg-open "$file"
}

# Pick an installed font and print its fontconfig entry.
ffont() {
	_shell_function_help "${1-}" 'ffont [fzf options ...]' \
		'Pick an installed font and print its fontconfig entry.' && return 0

	fc-list | fzf "$@"
}

# Clipboard helpers: `echo foo | copy`, `copy < file.txt`, `paste`
copy() {
	_shell_function_help "${1-}" 'copy < file' \
		'Copy standard input to the clipboard.' && return 0

	if command -v pbcopy >/dev/null 2>&1; then
		pbcopy
	elif command -v wl-copy >/dev/null 2>&1; then
		wl-copy
	elif command -v xclip >/dev/null 2>&1; then
		xclip -selection clipboard
	elif command -v xsel >/dev/null 2>&1; then
		xsel --clipboard --input
	else
		printf 'copy: no clipboard command found\n' >&2
		return 1
	fi
}

# Print clipboard contents to stdout so it can be piped or captured.
paste() {
	_shell_function_help "${1-}" 'paste' \
		'Print clipboard contents to standard output.' && return 0

	if command -v pbpaste >/dev/null 2>&1; then
		pbpaste
	elif command -v wl-paste >/dev/null 2>&1; then
		wl-paste --no-newline
	elif command -v xclip >/dev/null 2>&1; then
		xclip -selection clipboard -o
	elif command -v xsel >/dev/null 2>&1; then
		xsel --clipboard --output
	else
		printf 'paste: no clipboard command found\n' >&2
		return 1
	fi
}
