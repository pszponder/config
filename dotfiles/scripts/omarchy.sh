#!/usr/bin/env bash
set -euo pipefail

scripts=$(dirname -- "$(realpath -- "${BASH_SOURCE[0]}")")

require_omarchy() {
	if ! command -v omarchy >/dev/null; then
		printf 'Omarchy must be installed to run this command.\n' >&2
		exit 1
	fi
}

case ${1:-apply} in
apply)
	(($# <= 1)) || exit 2
	require_omarchy
	exec bash "$scripts/omarchy-apply.sh"
	;;
bootstrap)
	(($# == 1)) || exit 2
	require_omarchy
	bash "$scripts/omarchy-bootstrap.sh"
	exec bash "$scripts/omarchy-apply.sh"
	;;
webapps)
	shift
	if [[ ${1:-} == sync ]]; then
		require_omarchy
	fi
	exec bash "$scripts/omarchy-webapps.sh" "$@"
	;;
*)
	printf 'Usage: just dots omarchy [apply|bootstrap|webapps ...]\n' >&2
	exit 2
	;;
esac
