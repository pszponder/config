#!/usr/bin/env bash
set -euo pipefail

# @description Check both hook paths before installing either link.
# @arg $1 string Absolute path to the Git hooks directory.
# @arg $2 string Absolute path to the shared Betterleaks hook.
install_hooks() {
	local hooks_dir=$1 source=$2 hook target
	local -a hooks=(pre-commit pre-push)

	for hook in "${hooks[@]}"; do
		target="$hooks_dir/$hook"
		if [[ -e $target || -L $target ]] && [[ $(readlink -- "$target") != "$source" ]]; then
			printf 'An existing Git hook is installed at %s.\n' "$target" >&2
			return 1
		fi
	done

	mkdir -p -- "$hooks_dir"
	for hook in "${hooks[@]}"; do
		target="$hooks_dir/$hook"
		if [[ $(readlink -- "$target" 2>/dev/null || true) != "$source" ]]; then
			ln -sT -- "$source" "$target"
		fi
	done
}

# @description Install Betterleaks hooks for this checkout using Git's default hooks directory.
main() {
	local hooks_dir script_dir

	if command -v devenv >/dev/null; then
		printf 'Run devenv shell to install the Git hooks.\n'
		return 0
	fi

	if git config --get core.hooksPath >/dev/null; then
		printf 'This checkout already uses core.hooksPath.\n' >&2
		return 1
	fi
	hooks_dir=$(git rev-parse --path-format=absolute --git-path hooks)
	script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
	mise install betterleaks
	install_hooks "$hooks_dir" "$script_dir/check-betterleaks.sh"
	printf 'Betterleaks hooks are installed in %s.\n' "$hooks_dir"
}

main "$@"
