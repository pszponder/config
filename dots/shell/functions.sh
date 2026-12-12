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
