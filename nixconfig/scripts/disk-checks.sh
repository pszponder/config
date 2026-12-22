#!/usr/bin/env bash
# Run on the target in either installation workflow.
# Source from Bash before provisioning to validate the selected disk.

# Stop both local and streamed installers on a failed disk check.
die() {
	echo "$*" >&2
	exit 1
}

# Require an idle whole disk. Reject active mappings, swap and live media.
eligible() {
	local disk=$1
	[[ $disk =~ ^/dev/disk/by-id/[a-zA-Z0-9_.:+-]+$ && -b $disk ]] || return 1
	lsblk -Jpo NAME,TYPE,RO,MOUNTPOINTS,FSTYPE "$disk" |
		jq -e '.blockdevices | length == 1 and .[0].type == "disk" and
			all(.[] | recurse(.children[]?);
				(.type == "disk" or .type == "part") and .ro == false and
				(.mountpoints | all(. == null)) and .fstype != "iso9660")' >/dev/null
}

# Revalidate the device, mount point and partition labels immediately before use.
check_target() {
	local host=$1 disk=$2 device=$3
	udevadm settle --timeout=15
	eligible "$disk" && [[ $(readlink -f "$disk") == "$device" ]] || die "Disk changed or busy."
	[[ ! -e /dev/mapper/$host-crypt ]] || die "Encryption mapping already active."
	if mountpoint -q /mnt || [[ -L /mnt || (-e /mnt && (! -d /mnt || -n $(ls -A /mnt))) ]]; then
		die "/mnt must be empty and unmounted."
	fi
	# Disko locates these partitions by label. Another disk must not claim either.
	local labels
	labels=$(lsblk -nrpo NAME,PARTLABEL)
	while read -r part label; do
		case "$label" in
		disk-main-EFI | disk-main-system)
			[[ $(lsblk -dnpo PKNAME "$part") == "$device" ]] || die "Conflicting partition label on $part."
			;;
		esac
	done <<<"$labels"
}
