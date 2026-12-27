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
	cat >"$tmp/record" <<'STUB'
#!/bin/sh
# Record agent commands and argument boundaries in one append so pipeline stages do not interleave.
line=${0##*/}
for arg do
	line="$line <$arg>"
done
printf '%s\n' "$line" >>"$HOME/log"
STUB
	chmod +x "$tmp/record"
	for tool in claude codex opencode pi git; do
		ln -s "$tmp/record" "$tmp/bin/$tool"
	done

	local -a agent_aliases=(
		cc cld ccc ccr ccp ccj cco ccs cch ccplan ccedit ccyolo ccu ccd ccm
		cx cxe cxr cxm cxd cxf cxauto cxyolo
		oc occ ocr ocp ocj ocm ocplan ocweb ocserve ocu ocmcp
		pi pic pir pipr pij pim
	)
	local -a agent_functions=(
		ccq ccrev cccm ccerr ccw cxrev
		ocq ocrev occm ocerr ocw
		piq pirev picm pierr piw
		ask2 askall
	)

	# Assert that the interactive section ran, including shared functions and aliases.
	local checks='! command -v mise >/dev/null && test "$EDITOR" = nvim && test "$NVIM_APPNAME" = nvim-lazyvim &&
	test "$FZF_DEFAULT_OPTS_FILE" = "$HOME/.local/state/theme/current/theme/fzf.opts" &&
	alias up >/dev/null && type lt >/dev/null && type reload >/dev/null'
	local name
	for name in "${agent_aliases[@]}"; do
		checks+=" && alias $name >/dev/null"
	done
	for name in "${agent_functions[@]}"; do
		checks+=" && type $name >/dev/null"
	done
	run_shell bash --noprofile --norc -ic "source ./bash/bashrc; $checks"
	# NixOS /etc/zshenv restores the system PATH even under zsh -f.
	run_shell zsh -f -ic "PATH='$tmp/bin'; source ./zsh/zshrc; $checks"
	local fish_checks='test "$EDITOR" = nvim; and test "$NVIM_APPNAME" = nvim-lazyvim
	and test "$FZF_DEFAULT_OPTS_FILE" = "$HOME/.local/state/theme/current/theme/fzf.opts"
	and abbr -q up; and functions -q reload'
	for name in "${agent_aliases[@]}"; do
		fish_checks+="; and abbr -q $name"
	done
	for name in "${agent_functions[@]}"; do
		fish_checks+="; and functions -q $name"
	done
	# --no-config skips Fish's default autoload path, so point it at the copied functions.
	local fish_prefix='set -gx fish_function_path "$XDG_CONFIG_HOME/fish/functions"; source ./fish/config.fish'
	run_shell fish --no-config -ic "$fish_prefix
$fish_checks"

	# Exercise argument forwarding and prompt text across all three shells.
	local calls="ccq 'one two'; ccrev; cccm; ccerr; cxrev; ask2 'three four';
	ocq 'five'; ocrev; occm; ocerr; piq 'six'; pirev; picm; pierr; askall 'seven eight'"
	cat >"$tmp/expected" <<'EXPECTED'
claude <-p> <one two>
git <diff> <--staged>
claude <-p> <Review this diff for bugs, edge cases, and style issues>
git <diff> <--staged>
claude <-p> <Write a concise conventional commit message for this diff>
claude <-p> <Explain this error and suggest a fix>
git <diff> <--staged>
codex <exec> <Review this diff for bugs and style issues>
claude <-p> <three four>
codex <exec> <three four>
opencode <run> <five>
git <diff> <--staged>
opencode <run> <Review this diff for bugs, edge cases, and style issues>
git <diff> <--staged>
opencode <run> <Write a concise conventional commit message for this diff>
opencode <run> <Explain this error and suggest a fix>
pi <-p> <six>
git <diff> <--staged>
pi <-p> <Review this diff for bugs, edge cases, and style issues>
git <diff> <--staged>
pi <-p> <Write a concise conventional commit message for this diff>
pi <-p> <Explain this error and suggest a fix>
claude <-p> <seven eight>
codex <exec> <seven eight>
opencode <run> <seven eight>
pi <-p> <seven eight>
EXPECTED
	# Pipeline stages run concurrently, so compare the multiset of recorded commands.
	check_log() {
		if ! diff -u <(sort "$tmp/expected") <(sort "$tmp/log") >&2; then
			return 1
		fi
	}
	: >"$tmp/log"
	run_shell bash --noprofile --norc -ic "source ./bash/bashrc; $calls"
	check_log
	: >"$tmp/log"
	run_shell zsh -f -ic "PATH='$tmp/bin'; source ./zsh/zshrc; $calls"
	check_log
	: >"$tmp/log"
	run_shell fish --no-config -ic "$fish_prefix; $calls"
	check_log

	# Bash and Zsh expand the shared aliases interactively (eval parses after startup).
	local alias_calls="cc 'hi there' && cco 'model test' && cxe 'codex test' && cxauto && pipr 'pi test'"
	local alias_expected=$'claude <hi there>\nclaude <--model> <opus> <model test>\ncodex <exec> <codex test>\ncodex <-s> <workspace-write> <-a> <never>\npi <-p> <pi test>'
	: >"$tmp/log"
	run_shell bash --noprofile --norc -ic "source ./bash/bashrc; eval \"$alias_calls\""
	[[ $(<"$tmp/log") == "$alias_expected" ]]
	: >"$tmp/log"
	run_shell zsh -f -ic "PATH='$tmp/bin'; source ./zsh/zshrc; eval \"$alias_calls\""
	[[ $(<"$tmp/log") == "$alias_expected" ]]
	echo "Shell tests passed"
}

main "$@"
