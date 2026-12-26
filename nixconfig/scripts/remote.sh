#!/usr/bin/env bash
# Coordinate remote installation from the NixOS checkout.
# Verify the target and disk using the remote installation guide first.
set -euo pipefail
umask 077
# shellcheck source=scripts/disk-checks.sh
source scripts/disk-checks.sh
# shellcheck source=scripts/credentials.sh
source scripts/credentials.sh

# Use the selected installer identity and allow callers to stream data on stdin.
remote() {
	# shellcheck disable=SC2029
	ssh "${ssh_args[@]}" "$target" "$@"
}

# List firmware, memory and disk details needed to identify the target.
inspect() {
	echo "Template $host, target $target, port $port"
	remote 'set -eu
	hostname; uname -m; cat /etc/os-release
	if test -d /sys/firmware/efi; then echo UEFI; else echo "No UEFI"; fi
	grep MemTotal /proc/meminfo
	printf "kexec disabled: "; cat /proc/sys/kernel/kexec_load_disabled || :
	command -v kexec || :
	lsblk -o NAME,SIZE,TYPE,MODEL,SERIAL,FSTYPE,MOUNTPOINTS
	ls -l /dev/disk/by-id/' </dev/null
}

# Require an exact confirmation phrase and treat end of input as cancellation.
confirm() {
	local reply
	printf 'Type %s to proceed: ' "$1" >&2
	IFS= read -r reply && [[ $reply == "$1" ]] || die "Cancelled."
}

# Stage a temporary installer with its own SSH identity before handing off the host.
boot_installer() {
	inspect
	local sudo=
	if [[ $target != root@* ]]; then sudo="sudo -n"; fi
	remote "$sudo bash -se" <<'CHECK'
test "$(uname -m)" = x86_64
test -d /sys/firmware/efi
test "$(cat /proc/sys/kernel/kexec_load_disabled)" = 0
command -v kexec systemctl tar
test ! -e /sys/kernel/kexec_loaded || test "$(cat /sys/kernel/kexec_loaded)" = 0
CHECK
	[[ ! -e $state ]] || die "Previous session exists at $state. Review it before starting over."
	if command -v rom >/dev/null 2>&1; then
		rom build .#remote-installer -- --no-write-lock-file --out-link "$work/image"
	else
		nix build --no-write-lock-file --out-link "$work/image" .#remote-installer
	fi
	local required available
	required=$(du -Lb --total "$work/image/initrd.gz" "$work/image/bzImage" | tail -1 | cut -f1)
	available=$(df -B1 --output=avail "$work" | tail -1)
	((available >= required + 1024 * 1024)) || die "Insufficient runtime space for installer images and keys."
	echo "This will stop the running OS. Ensure backups, wired DHCP and recovery console access."
	confirm "BOOT $host $target"
	mkdir "$state" "$work/installer"
	ssh-keygen -q -t ed25519 -N '' -f "$state/admin"
	cp "$state/admin.pub" "$work/installer/admin.pub"
	ssh-keygen -q -t ed25519 -N '' -f "$work/installer/host"
	printf 'nixos-installer-%s %s\n' "$host" "$(cat "$work/installer/host.pub")" >"$state/known_hosts"
	printf '%s:%s\n' "${target#*@}" "$port" >"$state/endpoint"
	(
		cd "$work"
		cp image/initrd.gz initrd.gz
		chmod u+w initrd.gz
		truncate -s %4 initrd.gz
		printf '%s\n' installer installer/host installer/admin.pub | cpio --quiet -o -H newc --owner=0:0 >>initrd.gz
		cp image/bzImage bzImage
		sed '/^kexec -e$/d' image/kexec-boot >load
		grep -q '^kexec --load ' load
		tar -cf - bzImage initrd.gz load
	) | remote "$sudo bash -ec 'dir=\$(mktemp -d /run/nixos-boot.XXXXXXXX); cd \"\$dir\"; tar -xf -; bash load; sync; systemctl --no-block kexec'"
	echo "Wait for the installer, then inspect root@${target#*@}. Session keys are in $state."
}

# Send the shared disk checks to the installer and display the verified device.
check_disk() {
	[[ $disk =~ ^/dev/disk/by-id/[a-zA-Z0-9_.:+-]+$ ]] || die "Select a whole disk by stable ID."
	{
		cat scripts/disk-checks.sh
		cat <<'CHECK'
host=$1
disk=$2
device=$(readlink -f "$disk")
check_target "$host" "$disk" "$device"
lsblk -o NAME,MODEL,SERIAL,SIZE,FSTYPE,MOUNTPOINTS "$device"
CHECK
	} | remote "bash -seuo pipefail -- $host $disk"
}

# Read and confirm a nonempty credential without echoing either entry.
read_secret() {
	local repeat
	IFS= read -rs -p "$1: " secret
	echo >&2
	IFS= read -rs -p "Confirm $1: " repeat
	echo >&2
	[[ -n $secret && $secret == "$repeat" ]] || die "Empty or mismatched credential."
}

# Choose the saved installer identity only for a matching host and endpoint.
configure_connection() {
	port=${REMOTE_PORT:-22}
	[[ $port =~ ^[1-9][0-9]{0,4}$ && $port -le 65535 ]] || die "Invalid SSH port."
	# The staged initrd also contains a private host key. Keep the entire
	# workspace on tmpfs, including temporary files created by nixos-anywhere.
	runtime=${XDG_RUNTIME_DIR:?Set XDG_RUNTIME_DIR}
	[[ $runtime == /* && -d $runtime && -O $runtime && $(stat -Lc %a "$runtime") == 700 && $(stat -f -c %T "$runtime") == tmpfs ]] ||
		die "XDG_RUNTIME_DIR must be a private, user-owned directory on tmpfs (mode 0700)."
	work=$(mktemp -d "$runtime/nixos-remote.XXXXXXXX")
	state=$runtime/nixconfig-$host
	trap 'rm -rf "$work"' EXIT
	options=(BatchMode=yes StrictHostKeyChecking=yes ConnectTimeout=10 ControlPath=none)
	identity=${REMOTE_IDENTITY:-}
	if [[ $action != boot && -f $state/endpoint && $(cat "$state/endpoint") == "${target#*@}:$port" ]]; then
		identity=$state/admin
		options+=("UserKnownHostsFile=$state/known_hosts" "HostKeyAlias=nixos-installer-$host" GlobalKnownHostsFile=/dev/null)
	elif [[ -n ${REMOTE_KNOWN_HOSTS:-} ]]; then
		options+=("UserKnownHostsFile=$REMOTE_KNOWN_HOSTS")
	fi
	ssh_args=(-p "$port")
	any_args=(-p "$port")
	if [[ -n $identity ]]; then
		ssh_args+=(-i "$identity" -o IdentitiesOnly=yes)
		any_args+=(-i "$identity")
	fi
	for option in "${options[@]}"; do
		ssh_args+=(-o "$option")
		any_args+=(--ssh-option "$option")
	done
}

# Build first, confirm the exact disk, then provision using credentials held on tmpfs.
install_system() {
	# Build the system and Disko from the same snapshot before asking to erase.
	if command -v rom >/dev/null 2>&1; then
		rom build ".#install-$host" -- --no-write-lock-file --out-link "$work/build"
	else
		nix build --no-write-lock-file --out-link "$work/build" ".#install-$host"
	fi
	build=$work/build
	disk=$(jq -er .disk "$build/metadata")
	storage=$(jq -er .storage "$build/metadata")
	check_disk
	echo "Target $target, template $host, disk $disk, root storage $storage"
	if [[ $storage == plain ]]; then echo "WARNING: unencrypted root."; fi
	if ! jq -e .remoteAccess "$build/metadata" >/dev/null; then echo "SSH disabled after boot. You will need local access."; fi
	echo "WARNING: All data on this disk will be erased."
	confirm "ERASE $host $disk"
	set +x
	unset secret repeat
	mkdir "$work/extra"
	disk_args=()
	if [[ $storage != plain ]]; then
		read_secret "LUKS passphrase"
		printf '%s' "$secret" >"$work/disk.key"
		disk_args=(--disk-encryption-keys /run/nixconfig/disk.key "$work/disk.key")
	fi
	if [[ $storage == ssh ]]; then create_unlock_identity "$work/extra"; fi
	read_secret "Initial password for piotr"
	printf '%s\n' "$secret" | account_record >"$work/account"
	unset secret
	check_disk
	remote 'mkdir -m700 /run/nixconfig' </dev/null
	trap 'remote "rm -f /run/nixconfig/disk.key; rmdir /run/nixconfig" </dev/null || true; rm -rf "$work"' EXIT
	TMPDIR=$work "$build/anywhere/bin/nixos-anywhere" --target-host "$target" "${any_args[@]}" \
		--phases disko,install --no-substitute-on-destination \
		--store-paths "$build/disko" "$build/system" "${disk_args[@]}" --extra-files "$work/extra" </dev/null
	remote "nixos-enter --root /mnt --command 'chpasswd -e' && sync && touch /run/nixconfig-installed-$host" <"$work/account"
	echo "Installed $host. When ready, run just reboot-remote $host $target"
}

# Validate the endpoint and dispatch one operation. Disk changes require the live installer.
main() {
	action=${1:?Missing operation}
	host=${2:?Missing host template}
	target=${3:?Specify user@machine}
	[[ $host =~ ^[a-zA-Z0-9_-]+$ && -f hosts/$host/default.nix ]] || die "Unknown host template."
	[[ $target =~ ^[a-z_][a-z0-9_-]*@[a-zA-Z0-9][a-zA-Z0-9.-]*$ ]] || die "Expected user@hostname or user@IPv4."
	configure_connection
	case "$action" in
	inspect)
		inspect
		exit
		;;
	boot)
		boot_installer
		exit
		;;
	prepare | install | reboot) ;;
	*) die "Unknown operation" ;;
	esac
	[[ $target == root@* ]] || die "Connect to the live installer as root."
	# Evaluate uname on the target, even if the controller has a different architecture.
	# shellcheck disable=SC2016
	remote 'test "$(uname -m)" = x86_64 && test -d /sys/firmware/efi && grep -qx VARIANT_ID=installer /etc/os-release && command -v nixos-generate-config nixos-install' </dev/null || die "Expected an x86_64 UEFI NixOS installer."

	if [[ $action == reboot ]]; then
		remote "test -e /run/nixconfig-installed-$host" </dev/null || die "No completed installation for $host on this live system."
		confirm "REBOOT $host $target"
		remote "sync && systemctl --no-block reboot" </dev/null
		if [[ $identity == "$state/admin" ]]; then
			rm -f "$state"/{admin,admin.pub,known_hosts,endpoint}
			rmdir "$state"
		fi
		exit
	fi

	if [[ $action == prepare ]]; then
		disk=${4:?Select /dev/disk/by-id/ID from inspect-remote}
		check_disk
		remote 'nixos-generate-config --show-hardware-config --no-filesystems' </dev/null >"$work/hardware"
		bash scripts/bootstrap-hardware.sh "$host" "$disk" --from-stdin <"$work/hardware"
		exit
	fi

	install_system
}

main "$@"
