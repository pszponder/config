#!/usr/bin/env bash
# Install a selected host from the minimal NixOS live environment.
# Run as root and verify the target disk before confirming erasure.
set -euo pipefail

# Stop immediately and send the failure reason to stderr.
die() {
	echo "$*" >&2
	exit 1
}

# Print only the chosen value to stdout so the installer can capture it safely.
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

# Require a live UEFI session and configure the local or network build cache.
check_environment() {
	# Accept the previous opt-in flag for compatibility.
	[[ $# == 1 || ($# == 2 && $2 == --build-on-target) ]] || die "Usage: install.sh"
	[[ $EUID == 0 && -t 0 ]] || die "Run as root from an interactive live ISO terminal."
	if [[ ! -d /sys/firmware/efi ]] || ! mountpoint -q /iso; then
		die "Boot the NixOS ISO in UEFI mode."
	fi
	for tool in git nix nixos-install nixos-enter nixos-generate-config curl lsblk jq udevadm findmnt cryptsetup mkpasswd; do
		command -v "$tool" >/dev/null || die "Missing $tool"
	done
	export NIX_CONFIG="${NIX_CONFIG:-}
extra-experimental-features = nix-command flakes"
	# A local checkout may use a prepopulated, signed file cache on offline media.
	if [[ $1 == local && -n ${NIXOS_INSTALL_CACHE:-} ]]; then
		[[ $NIXOS_INSTALL_CACHE =~ ^/[a-zA-Z0-9_./-]+$ && -f $NIXOS_INSTALL_CACHE/nix-cache-info ]] || die "Invalid local binary cache."
		export NIX_CONFIG="$NIX_CONFIG
always-allow-substitutes = true
substituters = file://$NIXOS_INSTALL_CACHE"
	else
		export NIX_CONFIG="$NIX_CONFIG
extra-substituters = https://cache.numtide.com https://noctalia.cachix.org
extra-trusted-public-keys = niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g= noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
		curl -fsS --max-time 15 https://cache.nixos.org/nix-cache-info >/dev/null || die "Check network access and system time."
	fi
}

# Use a disposable clone so installing a host never edits the original checkout.
prepare_checkout() {
	# The EXIT trap needs this path after main returns.
	work=$(mktemp -d)
	trap 'rm -rf -- "$work"' EXIT
	if [[ $1 == remote ]]; then
		git clone --single-branch --branch main https://github.com/pszponder/config.git "$work/repo"
	else
		cd "$(dirname "$0")"
		[[ -z $(git status --porcelain) ]] || die "Use a clean Git checkout."
		origin=$(git remote get-url origin 2>/dev/null || true)
		git clone -q --no-local --single-branch .. "$work/repo"
		# Keep only credential-free GitHub origins.
		if [[ $origin =~ ^https://github\.com/[a-zA-Z0-9_.-]+/[a-zA-Z0-9_.-]+$ ]]; then
			git -C "$work/repo" remote set-url origin "$origin"
		else
			git -C "$work/repo" remote remove origin
		fi
	fi
	cd "$work/repo/nixconfig"
	# shellcheck source=scripts/credentials.sh
	source scripts/credentials.sh
	# shellcheck source=scripts/disk-checks.sh
	source scripts/disk-checks.sh
}

# Choose one host and deduplicate stable disk IDs by their underlying device.
select_target() {
	local template id choice
	local -a hosts disks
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
	check_target "$host" "$disk" "$device"
}

# Evaluate the selected host and build Disko before asking to erase anything.
prepare_layout() {
	local config target
	local -a files
	# Refresh only the temporary clone, including when reinstalling a known host.
	files=("hosts/$host/hardware-configuration.nix" "hosts/$host/disk.nix")
	rm -f -- "${files[@]}"
	bash scripts/bootstrap-hardware.sh "$host" "$disk"
	git add -- "${files[@]}"
	config=".#nixosConfigurations.$host.config"
	storage=$(nix eval --raw "$config.machine.storage")
	case "$storage" in
	console) layout="LUKS2 (console unlock)" ;;
	ssh)
		command -v ssh-keygen >/dev/null || die "Missing ssh-keygen"
		layout="LUKS2 (SSH or console unlock)"
		;;
	plain) layout="UNENCRYPTED" ;;
	*) die "Unsupported storage mode" ;;
	esac
	target=$(nix eval --raw "$config.disko.devices.disk" --apply 'd: assert builtins.attrNames d == [ "main" ]; d.main.device')
	[[ $target == "$disk" ]] || die "Configured target does not match the selected disk."
	echo "Available live store space:"
	df -h /nix/store
	echo "Evaluating $host before changing any disk."
	nix eval --no-write-lock-file --raw "$config.system.build.toplevel.drvPath" >/dev/null
	script=$(nix build --no-write-lock-file --no-link --print-out-paths "$config.system.build.diskoScript")
	[[ -x $script ]] || die "Incomplete Disko build."
}

# Display disk identity and storage mode. Only an explicit y authorizes erasure.
confirm_erasure() {
	printf '\nHost: %s\nDisk: %s\nLayout: UEFI, %s, ext4, zram\n' "$host" "$disk" "$layout"
	lsblk -o NAME,MODEL,SERIAL,SIZE,FSTYPE,MOUNTPOINTS "$disk"
	echo "WARNING: $host will build after erasure. If the build fails, boot from the USB to retry."
	echo "WARNING: All data on this disk will be erased."
	if ! IFS= read -r -p "Erase $device? [y/N] " confirmation || [[ ${confirmation,,} != y ]]; then
		die "Cancelled. No disk changes."
	fi
}

# Confirm credentials, recheck the target and partition it using the reviewed script.
provision_disk() {
	# Keep secrets out of command arguments and exported variables.
	unset passphrase repeated IN_DISKO_TEST
	local passphrase repeated
	if [[ $storage == plain ]]; then
		echo "Choose a strong account password for sudo."
	else
		echo "Choose a strong passphrase for LUKS and the initial account password."
	fi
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
	account_line=$(printf '%s\n' "$passphrase" | account_record)
	check_target "$host" "$disk" "$device"
	if [[ $storage == plain ]]; then
		"$script" </dev/null
	else
		# Disko reads the passphrase twice from stdin for a fresh LUKS volume.
		printf '%s\n' "$passphrase" "$passphrase" | "$script"
	fi
	unset passphrase
}

# Verify both root and EFI belong to the selected disk before installing.
verify_mounts() {
	local mapping boot
	# Do not install into the live root or an unrelated mount.
	if [[ $storage == plain ]]; then
		mapping=$(findmnt -nro SOURCE -M /mnt -t ext4)
		[[ $(lsblk -dnpo PKNAME "$mapping") == "$device" ]] || die "Wrong root disk."
	else
		mapping="/dev/mapper/$host-crypt"
		[[ $(findmnt -nro MAJ:MIN -M /mnt -t ext4) == "$(lsblk -dnro MAJ:MIN "$mapping")" ]] || die "Wrong root mount."
	fi
	boot=$(findmnt -nro SOURCE -M /mnt/boot -t vfat)
	[[ $(lsblk -dnpo PKNAME "$boot") == "$device" ]] || die "Wrong EFI mount."
	lsblk -snrpo NAME "$mapping" | grep -Fx "$device" >/dev/null || die "Wrong root disk."
}

# Install the evaluated host, set the account password and preserve the checkout.
install_system() {
	if [[ $storage == ssh ]]; then create_unlock_identity /mnt; fi
	nixos-install --no-root-passwd --flake ".#$host"
	printf '%s\n' "$account_line" | nixos-enter --root /mnt --command 'chpasswd -e'
	unset account_line
	destination=/mnt/home/piotr/repos/github/pszponder/config
	[[ ! -e $destination && ! -L $destination ]] || die "Refusing to replace $destination."
	mkdir -p "$(dirname "$destination")"
	cp -aT "$work/repo" "$destination"
	nixos-enter --root /mnt --command 'chown -R piotr:users /home/piotr'
	sync
	echo "Installed $host. Power off, remove the ISO, then boot."
	if [[ $storage != plain ]]; then echo "Unlock the encrypted root at boot."; fi
	echo "After boot, connect to the network and run as piotr: bash ~/repos/github/pszponder/config/setup.sh dots"
}

# Keep the selected device and password hash scoped to this installation.
main() {
	local host disk device layout storage script
	check_environment "$@"
	prepare_checkout "$1"
	select_target
	prepare_layout
	confirm_erasure

	# Do not inherit an exported account_line. Only the hash crosses phases.
	set +x
	unset account_line
	local account_line
	provision_disk
	verify_mounts
	install_system
}

# Parse the whole script before taking interactive input from the terminal.
if [[ -z ${BASH_SOURCE[0]:-} ]]; then
	main remote "$@" </dev/tty
else
	main local "$@"
fi
