#!/usr/bin/env bash
# Exercise installation against the disposable deployment guest.
# The deploy harness supplies the workspace and SSH destination.
set -euo pipefail

main() {
	work=$1
	target=$2
	disk=/dev/disk/by-id/virtio-phase4
	just prepare-remote probe "$target" "$disk"
	if just prepare-remote probe "$target" "$disk"; then exit 1; fi
	if just install-remote probe "$target" <<<"cancel" >"$work/cancel" 2>&1; then exit 1; fi
	grep -F 'Cancelled.' "$work/cancel"
	[[ $(du -B1 "$work/disk" | cut -f1) == 0 ]]
	head -c24 /dev/urandom | base64 >"$work/luks"
	head -c24 /dev/urandom | base64 >"$work/password"
	{
		printf 'ERASE probe %s\n' "$disk"
		cat "$work/luks" "$work/luks" "$work/password" "$work/password"
	} | just install-remote probe "$target"
	ssh -F /dev/null -o StrictHostKeyChecking=yes -o UserKnownHostsFile="$XDG_RUNTIME_DIR/nixconfig-probe/known_hosts" -o HostKeyAlias=nixos-installer-probe -i "$XDG_RUNTIME_DIR/nixconfig-probe/admin" -p "$REMOTE_PORT" "$target" 'test ! -e /run/nixconfig/disk.key && test -e /mnt/etc/NIXOS'
	printf "REBOOT probe %s\n" "$target" | just reboot-remote probe "$target"
}

main "$@"
