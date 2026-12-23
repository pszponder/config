#!/usr/bin/env bash
# Load the checked-in startup files in real interactive Bash, Zsh and Fish.
# A minimal PATH hides optional integrations and keeps the developer's hooks out.
# Child shells expand the quoted assertions in their own environment.
# shellcheck disable=SC2016
set -euo pipefail

# Run one interpreter with a clean environment and reject unexpected startup errors.
run_shell() {
	local shell=$1
	shift
	echo "Checking $shell startup"
	if ! env -i HOME="$tmp" XDG_CONFIG_HOME="$tmp/config" TERM=xterm PATH="$tmp/bin" \
		"$(command -v "$shell")" "$@" </dev/null >"$tmp/out" 2>"$tmp/err"; then
		cat "$tmp/out" "$tmp/err" >&2
		return 1
	fi
	# Interactive Bash without a controlling terminal reports these two diagnostics.
	if grep -Ev '^bash: (cannot set terminal process group|no job control)' "$tmp/err" >&2; then
		return 1
	fi
}

# Check startup and interactive helpers with optional tools absent from PATH.
main() {
	cd "$(dirname "$0")/../dots"
	tmp=$(mktemp -d)
	trap 'rm -rf -- "$tmp"' EXIT
	mkdir "$tmp/bin" "$tmp/config"
	cp -R shell fish "$tmp/config/"
	# Shells pick up the theme's fzf colours only once `theme set` wrote them.
	mkdir -p "$tmp/.local/state/theme/current/theme"
	: >"$tmp/.local/state/theme/current/theme/fzf.opts"
	for tool in cat chmod mkdir mv rm uname; do
		ln -s "$(command -v "$tool")" "$tmp/bin/$tool"
	done

	# Assert that the interactive section ran, including shared functions and aliases.
	checks='! command -v mise >/dev/null && test "$EDITOR" = nvim && test "$NVIM_APPNAME" = nvim-lazyvim &&
	test "$FZF_DEFAULT_OPTS_FILE" = "$HOME/.local/state/theme/current/theme/fzf.opts" &&
	alias up >/dev/null && type lt >/dev/null && type reload >/dev/null'
	run_shell bash --noprofile --norc -ic "source ./bash/bashrc; $checks"
	# NixOS /etc/zshenv restores the system PATH even under zsh -f.
	run_shell zsh -f -ic "PATH='$tmp/bin'; source ./zsh/zshrc; $checks"
	run_shell fish --no-config -ic 'source ./fish/config.fish
	test "$EDITOR" = nvim; and test "$NVIM_APPNAME" = nvim-lazyvim
	and test "$FZF_DEFAULT_OPTS_FILE" = "$HOME/.local/state/theme/current/theme/fzf.opts"
	and abbr -q up; and functions -q reload'
	echo "Shell tests passed"
}

main "$@"
