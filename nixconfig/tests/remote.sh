#!/usr/bin/env bash
# Verify remote installation behavior using the test harness.
# Run from nixconfig with the dependencies listed in docs/testing.md.
set -euo pipefail
umask 077
# shellcheck source=scripts/credentials.sh
source scripts/credentials.sh

# Stop the guest before deleting its temporary disk and test credentials.
cleanup() {
	if [[ -n $vm ]]; then
		kill "$vm" 2>/dev/null || true
		wait "$vm" || true
	fi
	rm -rf "$work"
}

# Start QEMU in the background and save its PID for readiness checks and cleanup.
boot() {
	: >console
	qemu-system-x86_64 -enable-kvm -cpu host -m 6144 -smp 2 -no-reboot -display none -monitor none -serial stdio \
		-drive "if=pflash,format=raw,readonly=on,file=$fixtures/firmware/FV/OVMF_CODE.fd" \
		-drive if=pflash,format=raw,file=vars.fd \
		-drive "file=disk.raw,format=raw,if=none,id=test" -device "virtio-blk-pci,drive=test,serial=$serial" \
		-nic "user,model=virtio-net-pci,restrict=on,hostfwd=tcp:127.0.0.1:$port-:22,hostfwd=tcp:127.0.0.1:$unlock_port-:2222" \
		"$@" <&3 >console &
	vm=$!
}

# Use the current boot phase's account on the isolated guest.
remote() {
	ssh -F /dev/null -o BatchMode=yes -o ConnectTimeout=3 -o IdentitiesOnly=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -i "$work/key" -p "$port" "$user@127.0.0.1" "$@"
}

# Retry the supplied probe while the guest boots and show diagnostics on timeout.
await_guest() {
	for ((i = 0; i < 100; i++)); do
		kill -0 "$vm" || break
		if "$@" 2>/dev/null; then return; fi
		sleep 1
	done
	tail -40 console >&2
	exit 1
}

# Run a switch or rollback with the disposable guest's sudo credentials.
rebuild() {
	# Detach from the terminal so the sudo prompt reads the generated password.
	setsid --wait nixos-rebuild switch --no-reexec --target-host piotr@127.0.0.1 --sudo --ask-sudo-password "$@" <password
}

# Boot the installer and provision the fixture disk before shutting the guest down.
install_guest() {
	echo 'Booting the installer'
	user=root
	boot -kernel "$fixtures/installer/bzImage" -initrd "$fixtures/installer/initrd.gz" -append "$(cat "$fixtures/cmdline")" -fw_cfg "name=opt/test-key,file=$work/key.pub"
	await_guest remote true
	remote 'lsblk -d -o NAME,SERIAL,SIZE'
	remote "test \"\$(cat /sys/block/vda/serial)\" = '$serial' && test -d /sys/firmware/efi"
	"$fixtures/anywhere/bin/nixos-anywhere" --target-host root@127.0.0.1 -p "$port" -i "$work/key" \
		--phases disko,install --no-substitute-on-destination \
		--store-paths "$fixtures/disko" "$fixtures/system" \
		"${disk_args[@]}" \
		--extra-files "$work/extra"
	account_record <password | remote "nixos-enter --root /mnt --command 'chpasswd -e'"
	remote 'sync && systemctl poweroff' || [[ $? == 255 ]]
	timeout 60 tail --pid="$vm" -f /dev/null
	wait "$vm"
	vm=
}

# Unlock the selected storage mode and verify the installed system over SSH.
verify_boot() {
	echo 'Booting the installed system'
	user=piotr
	boot
	case "$VM_STORAGE" in
	ssh)
		printf '[127.0.0.1]:%s %s\n' "$unlock_port" "$(cat extra/etc/secrets/initrd/ssh_host_ed25519_key.pub)" >known_hosts
		await_guest ssh-keyscan -T 2 -t ed25519 -p "$unlock_port" 127.0.0.1
		# The normal admin key must not grant access to the early boot environment.
		if timeout 20 ssh -F /dev/null -o BatchMode=yes -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes \
			-o UserKnownHostsFile="$work/known_hosts" -i "$work/key" -p "$unlock_port" root@127.0.0.1 true 2>rejected; then
			exit 1
		fi
		grep -F 'Permission denied' rejected
		mkfifo answer
		exec 4<>answer
		timeout 90 ssh -tt -F /dev/null -o BatchMode=yes -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes -o UserKnownHostsFile="$work/known_hosts" -i "$work/unlock" -p "$unlock_port" root@127.0.0.1 <&4 >prompt 2>&1 &
		agent=$!
		await_guest grep -iq passphrase prompt
		cat disk.key >&4
		printf '\r' >&4
		wait "$agent" || [[ $? == 255 ]]
		;;
	console)
		await_guest grep -iq passphrase console
		cat disk.key >&3
		printf '\r' >&3
		;;
	esac
	await_guest remote true
	remote 'grep -qx first /etc/test-version && test ! -e /tmp/disk.key && touch ~/persisted'
	if [[ $VM_STORAGE == plain ]]; then
		remote "sudo -Sk lsblk -no TYPE /dev/vda2" <password | grep -x part
		remote "findmnt -nro SOURCE -M / -t ext4" | grep -Fx /dev/vda2
	else
		remote "sudo -Sk cryptsetup status remote-test-crypt" <password | grep -i LUKS2
	fi
}

# Check signature enforcement and persistence across an update and rollback.
verify_rollback() {
	export NIX_SSHOPTS="-F /dev/null -o IdentitiesOnly=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -i $work/key -p $port"
	# Sign only a temporary cache, leaving the controller store unchanged.
	update=$(readlink -f "$fixtures/update")
	if nix copy --to ssh-ng://piotr@127.0.0.1 "$update" 2>unsigned.log; then
		echo "Guest accepted an unsigned update" >&2
		exit 1
	fi
	grep -Ei "signature|signed" unsigned.log
	bash "$copy_signed" piotr@127.0.0.1 "$update" "$work/signing.key"
	rebuild --store-path "$update"
	remote 'grep -qx second /etc/test-version && test -f ~/persisted'
	rebuild --rollback
	remote 'grep -qx first /etc/test-version && test -f ~/persisted'
	echo "Remote installation, $VM_STORAGE boot, update and rollback passed"
}

# Build isolated fixtures for the requested storage mode and run the VM lifecycle.
main() {
	copy_signed=$PWD/scripts/copy-signed.sh
	export VM_STORAGE=${1:-ssh}
	case "$VM_STORAGE" in ssh | console | plain) ;; *) exit 2 ;; esac
	work=$(mktemp -d /tmp/remote-test.XXXXXXXX)
	vm=
	trap cleanup EXIT
	fixtures=$work/fixtures
	ssh-keygen -q -t ed25519 -N '' -f "$work/key"
	ssh-keygen -q -t ed25519 -N "" -f "$work/unlock"
	export VM_PUBLIC_KEY VM_UNLOCK_KEY VM_SIGNING_KEY
	VM_UNLOCK_KEY=$(cat "$work/unlock.pub")
	nix key generate-secret --key-name remote-test-1 >"$work/signing.key"
	VM_SIGNING_KEY=$(nix key convert-secret-to-public <"$work/signing.key")
	VM_PUBLIC_KEY=$(cat "$work/key.pub")
	nix build --impure --expr 'import ./tests/remote.nix { inherit (builtins.getFlake (toString ./.)) inputs; }' --out-link "$fixtures"
	cd "$work"
	mkdir -p extra/etc
	head -c 24 /dev/urandom | base64 | tr -d '\n' >disk.key
	head -c 24 /dev/urandom | base64 >password
	disk_args=()
	if [[ $VM_STORAGE != plain ]]; then disk_args=(--disk-encryption-keys /tmp/disk.key "$work/disk.key"); fi
	if [[ $VM_STORAGE == ssh ]]; then create_unlock_identity "$work/extra"; fi
	port=$((20000 + RANDOM))
	unlock_port=$((port + 1))
	serial=${work##*.}
	truncate -s 12G disk.raw
	cp "$fixtures/firmware/FV/OVMF_VARS.fd" vars.fd
	chmod u+w vars.fd
	mkfifo input
	exec 3<>input
	install_guest
	verify_boot
	verify_rollback
}

main "$@"
