#!/usr/bin/env bash
# Copy a reviewed system closure without granting the SSH user daemon trust.
# Requires the target to trust the signing key used for the transfer.
set -euo pipefail
umask 077

main() {
	target=${1:?Usage: copy-signed.sh USER@HOST SYSTEM_PATH SIGNING_KEY}
	system=$(realpath -e "${2:?Missing system path}")
	key=$(realpath -e "${3:?Missing signing key}")
	[[ $target =~ ^[a-z_][a-z0-9_-]*@[a-zA-Z0-9][a-zA-Z0-9.-]*$ ]] || exit 2
	[[ $system == /nix/store/* && -x $system/bin/switch-to-configuration ]] || exit 2
	[[ -f $key && $key != /nix/store/* && $(stat -c %a "$key") =~ ^[46]00$ ]] || exit 2
	work=$(mktemp -d /tmp/signed-copy.XXXXXXXX)
	trap 'rm -rf "$work"' EXIT
	# Keep the signing key path out of the URI and never sign the local store in place.
	ln -s "$key" "$work/key"
	nix copy --to "file://$work/cache?secret-key=$work/key&compression=none" "$system"
	nix copy --from "file://$work/cache" --to "ssh-ng://$target" "$system"
}

main "$@"
