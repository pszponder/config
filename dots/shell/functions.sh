lt() {
	local level=${1:-2} # default to 2 if no argument is passed
	eza --tree --level="$level" --long --icons=auto --git
}

lta() {
	local level=${1:-2} # default to 2 if no argument is passed
	eza --tree --level="$level" --long --icons=auto --git --all
}

ff() {
	local query="$*"
	fzf --query="$query" --preview 'bat --style=numbers --color=always {}'
}

# Pick a file with fzf and open it in Neovim.
fedit() {
	local file
	file=$(fzf --no-multi) || return
	nvim -- "$file"
}

# Search files under the home directory and print the selected path.
fhome() {
	find "$HOME" -type f -print 2>/dev/null | fzf --no-multi
}

# Pick a directory under the current directory and switch to it.
fcd() {
	local directory
	directory=$(find . -type d -print 2>/dev/null | fzf --no-multi) || return
	cd -- "$directory" || return
}

# Pick a file with fzf and open it with the default desktop app.
fopen() {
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
	fc-list | fzf "$@"
}

# Clipboard helpers: `echo foo | copy`, `copy < file.txt`, `paste`
copy() {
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
