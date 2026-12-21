#!/usr/bin/env bash
# Scan Git changes before committing or pushing.
# Requires Betterleaks on PATH and Git's hook arguments.
set -euo pipefail

# @description Scan staged changes with the installed Betterleaks CLI.
# @arg $1 string Path to Betterleaks.
# @arg $2 string Betterleaks Git help text used to detect the supported flags.
scan_staged() {
	local scanner=$1 git_help=$2

	if [[ $git_help == *--log-opts* ]]; then
		"$scanner" git --pre-commit --staged --redact --no-banner .
	else
		git diff --cached --no-ext-diff --no-textconv --no-color --src-prefix=a/ --dst-prefix=b/ |
			"$scanner" stdin --git-diff --redact
	fi
}

# @description Scan history reachable from a pushed object, skipping deleted refs.
# @arg $1 string Path to Betterleaks.
# @arg $2 string Betterleaks Git help text used to detect the supported flags.
# @arg $3 string Git object ID supplied by Git.
scan_history() {
	local scanner=$1 git_help=$2 object_id=$3

	if [[ ! $object_id =~ ^([a-f0-9]{40}|[a-f0-9]{64})$ ]]; then
		printf 'Invalid pushed Git object ID: %s\n' "$object_id" >&2
		return 1
	fi
	if [[ $object_id =~ ^0+$ ]]; then
		return 0
	fi

	if [[ $git_help == *--log-opts* ]]; then
		"$scanner" git --redact --no-banner --log-opts="$object_id" . </dev/null
	else
		"$scanner" git --redact --revision="$object_id" . </dev/null
	fi
}

# @description Dispatch the installed Git hook and keep findings redacted.
main() {
	local hook=${0##*/} scanner git_help object_id

	if ! scanner=$(mise which betterleaks 2>/dev/null) || [[ ! -x $scanner ]]; then
		printf 'Betterleaks is required. Run mise install betterleaks.\n' >&2
		return 1
	fi
	git_help=$("$scanner" git --help)

	case "${hook%.legacy}" in
	pre-commit) scan_staged "$scanner" "$git_help" ;;
	pre-push)
		while read -r _ object_id _ _; do
			scan_history "$scanner" "$git_help" "$object_id"
		done
		;;
	*)
		printf 'Expected a pre-commit or pre-push hook.\n' >&2
		return 1
		;;
	esac
}

main "$@"
