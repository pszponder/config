#!/usr/bin/env bash
set -euo pipefail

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

check_target() {
	udevadm settle --timeout=15
	eligible "$disk" && [[ $(readlink -f "$disk") == "$device" ]] || die "Disk changed or busy."
	[[ ! -e /dev/mapper/$host-crypt ]] || die "Encryption mapping already active."
	if [[ ! -d /mnt || -n $(ls -A /mnt) ]] || mountpoint -q /mnt; then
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

choose() {
	local PS3="$1 (number, Ctrl-C to cancel): " item
	shift
	(($#)) || die "No eligible choices for $PS3"
	select item in "$@"; do
		[[ -n $item ]] || continue
		printf '%s\n' "$item"
		return
	done
	exit 1
}

main() {
	local build_on_target=false
	case ${2:-} in
	"") ;;
	--build-on-target) build_on_target=true ;;
	*) die "Usage: install.sh [--build-on-target]" ;;
	esac
	(($# <= 2)) || die "Usage: install.sh [--build-on-target]"
	[[ $EUID == 0 && -t 0 ]] || die "Run as root from an interactive live ISO terminal."
	if [[ ! -d /sys/firmware/efi ]] || ! mountpoint -q /iso; then
		die "Boot the NixOS ISO in UEFI mode."
	fi
	for tool in git nix nixos-install nixos-enter nixos-generate-config curl lsblk jq udevadm findmnt cryptsetup mkpasswd; do
		command -v "$tool" >/dev/null || die "Missing $tool"
	done
	export NIX_CONFIG="${NIX_CONFIG:-}
extra-experimental-features = nix-command flakes
extra-substituters = https://cache.numtide.com
extra-trusted-public-keys = niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
	curl -fsS --max-time 15 https://cache.nixos.org/nix-cache-info >/dev/null || die "Check network access and system time."
	work=$(mktemp -d)
	trap 'rm -rf -- "$work"' EXIT
	if [[ $1 == remote ]]; then
		git clone --single-branch --branch main https://github.com/pszponder/nixconfig.git "$work/repo"
	else
		cd "$(dirname "$0")"
		[[ -z $(git status --porcelain) ]] || die "Use a clean Git checkout."
		origin=$(git remote get-url origin 2>/dev/null || true)
		git clone -q --no-local --single-branch . "$work/repo"
		# Keep only credential-free GitHub origins.
		if [[ $origin =~ ^https://github\.com/[a-zA-Z0-9_.-]+/[a-zA-Z0-9_.-]+$ ]]; then
			git -C "$work/repo" remote set-url origin "$origin"
		else
			git -C "$work/repo" remote remove origin
		fi
	fi
	cd "$work/repo"

	hosts=()
	for template in hosts/*/default.nix; do
		[[ -f $template ]] || continue
		hosts+=("$(basename "$(dirname "$template")")")
	done
	host=$(choose Host "${hosts[@]}")
	udevadm settle --timeout=15
	declare -A seen=()
	disks=()
	for id in /dev/disk/by-id/*; do
		eligible "$id" || continue
		device=$(readlink -f "$id")
		[[ -z ${seen[$device]:-} ]] || continue
		seen[$device]=1
		disks+=("$id $(lsblk -dnro SIZE,MODEL "$id")")
	done
	choice=$(choose Disk "${disks[@]}")
	disk=${choice%% *}
	device=$(readlink -f "$disk")
	check_target

	# Refresh only the temporary clone, including when reinstalling a known host.
	files=("hosts/$host/hardware-configuration.nix" "hosts/$host/disk.nix")
	rm -f -- "${files[@]}"
	bash scripts/bootstrap-hardware.sh "$host" "$disk"
	git add -- "${files[@]}"
	config=".#nixosConfigurations.$host.config"
	target=$(nix eval --raw "$config.disko.devices.disk" --apply 'd: assert builtins.attrNames d == [ "main" ]; d.main.device')
	[[ $target == "$disk" ]] || die "Configured target does not match the selected disk."
	build() {
		nix build --no-write-lock-file --no-link --print-out-paths "$config.system.build.$1"
	}
	local -a install_args
	echo "Available live store space:"
	df -h /nix/store
	if $build_on_target; then
		echo "Evaluating $host before changing any disk."
		nix eval --no-write-lock-file --raw "$config.system.build.toplevel.drvPath" >/dev/null
		install_args=(--flake ".#$host")
	else
		echo "Building $host before changing any disk."
		system=$(build toplevel)
		[[ -x $system/bin/switch-to-configuration ]] || die "Incomplete system build."
		install_args=(--system "$system")
	fi
	script=$(build diskoScript)
	[[ -x $script ]] || die "Incomplete Disko build."

	printf '\nHost: %s\nDisk: %s\nLayout: UEFI, LUKS2, ext4, zram\n' "$host" "$disk"
	lsblk -o NAME,MODEL,SERIAL,SIZE,FSTYPE,MOUNTPOINTS "$disk"
	if $build_on_target; then
		echo "WARNING: $host will build on the target disk after erasure. A failed build can leave it unbootable."
	fi
	echo "WARNING: All data on this disk will be erased."
	read -r -p "Type ERASE ${disk##*/} to continue: " confirmation
	[[ $confirmation == "ERASE ${disk##*/}" ]] || die "Cancelled. No disk changes."
	# Keep secrets out of command arguments, exported variables and trace output.
	set +x
	unset passphrase repeated account_hash IN_DISKO_TEST
	local passphrase repeated account_hash
	echo "Choose a strong passphrase for LUKS, screen unlock and sudo."
	while true; do
		IFS= read -rs -p "Passphrase: " passphrase
		echo
		# Disko uses echo, which treats values such as -n as options.
		if [[ -z $passphrase || $passphrase =~ ^-[neE]+$ ]]; then
			echo "Empty or unsupported passphrase. Try again."
			continue
		fi
		IFS= read -rs -p "Confirm passphrase: " repeated
		echo
		[[ $passphrase == "$repeated" ]] && break
		echo "Passphrases did not match. Try again."
	done
	unset repeated
	account_hash=$(printf '%s\n' "$passphrase" | mkpasswd --method=yescrypt --stdin)
	[[ $account_hash == \$y\$* ]] || die "Could not hash account password."
	check_target
	# Disko reads the passphrase twice from stdin for a fresh LUKS volume.
	printf '%s\n' "$passphrase" "$passphrase" | "$script"
	unset passphrase

	# Do not install into the live root or an unrelated mount.
	mapping="/dev/mapper/$host-crypt"
	[[ $(findmnt -nro MAJ:MIN -M /mnt -t ext4) == "$(lsblk -dnro MAJ:MIN "$mapping")" ]] || die "Wrong root mount."
	boot=$(findmnt -nro SOURCE -M /mnt/boot -t vfat)
	[[ $(lsblk -dnpo PKNAME "$boot") == "$device" ]] || die "Wrong EFI mount."
	lsblk -snrpo NAME "$mapping" | grep -Fx "$device" >/dev/null || die "Wrong encrypted disk."
	nixos-install --no-root-passwd "${install_args[@]}"
	printf 'piotr:%s\n' "$account_hash" | nixos-enter --root /mnt --command 'chpasswd -e'
	unset account_hash
	destination=/mnt/home/piotr/repos/github/pszponder/nixconfig
	[[ ! -e $destination && ! -L $destination ]] || die "Refusing to replace $destination."
	mkdir -p "$(dirname "$destination")"
	cp -aT "$work/repo" "$destination"
	nixos-enter --root /mnt --command 'chown -R piotr:users /home/piotr'
	sync
	echo "Installed $host. Power off, remove the ISO, then boot and enter your disk passphrase."
}

# Parse the whole script before taking interactive input from the terminal.
if [[ -z ${BASH_SOURCE[0]:-} ]]; then
	main remote "$@" </dev/tty
else
	main local "$@"
fi
