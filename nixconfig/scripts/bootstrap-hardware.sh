#!/usr/bin/env bash
# Prepare host hardware configuration for installation.
# Run on the target with a stable whole-disk identifier.
set -euo pipefail

main() {
	host=${1:?Usage: bootstrap-hardware.sh HOST /dev/disk/by-id/ID}
	disk=${2:?Specify a whole disk under /dev/disk/by-id/}
	dir="hosts/$host"

	if [[ ! $host =~ ^[a-zA-Z0-9_-]+$ || ! -f $dir/default.nix ]]; then
		echo "Create a host template first." >&2
		exit 1
	fi
	[[ $disk =~ ^/dev/disk/by-id/[a-zA-Z0-9_.:+-]+$ ]] || exit 1
	if [[ ${3:-} != --from-stdin ]]; then
		[[ -b $disk && $(lsblk -dnro TYPE "$disk") == disk ]] || exit 1
	fi
	for file in hardware-configuration.nix disk.nix; do
		if [[ -e $dir/$file || -L $dir/$file ]]; then
			echo "Refusing to replace $dir/$file." >&2
			exit 1
		fi
	done

	tmp=$(mktemp -d "$dir/.hardware.XXXXXXXX")
	trap 'rm -f "$tmp/hardware-configuration.nix" "$tmp/disk.nix"; rmdir "$tmp"' EXIT
	if [[ ${3:-} == --from-stdin ]]; then
		cat >"$tmp/hardware-configuration.nix"
	else
		run=()
		if ((EUID != 0)); then run=(sudo); fi
		"${run[@]}" nixos-generate-config --show-hardware-config --no-filesystems >"$tmp/hardware-configuration.nix"
	fi
	test -s "$tmp/hardware-configuration.nix"
	printf '{\n  disko.devices.disk.main.device = "%s";\n}\n' "$disk" >"$tmp/disk.nix"
	ln "$tmp/hardware-configuration.nix" "$dir/hardware-configuration.nix"
	ln "$tmp/disk.nix" "$dir/disk.nix"
	echo "Review $dir/{hardware-configuration,disk}.nix and add both files to Git."
}

main "$@"
