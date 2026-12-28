#!/usr/bin/env bash
# Exercise installation from a live ISO in a disposable VM.
# Run from nixconfig with the VM dependencies in docs/testing.md.
set -euo pipefail
umask 077

# Stop the guest before deleting its temporary disk and test credentials.
cleanup() {
	if [[ -n $vm ]]; then
		kill "$vm" 2>/dev/null || true
		wait "$vm" || true
	fi
	rm -rf "$work"
	if [[ -n $runtime ]]; then rm -rf "$runtime"; fi
}

# Start QEMU in the background and save its PID for readiness checks and cleanup.
boot() {
	qemu-system-x86_64 -enable-kvm -cpu host -m 8192 -smp 4 -no-reboot -display none -monitor none -serial stdio \
		-vga none -device virtio-vga \
		-drive "if=pflash,format=raw,readonly=on,file=$work/live/firmware/FV/OVMF_CODE.fd" \
		-drive "if=pflash,format=raw,file=$work/vars" \
		-drive "file=$work/disk,format=raw,if=none,id=test" -device "virtio-blk-pci,drive=test,serial=install" \
		-drive "file=$work/control,format=raw,if=none,id=control" -device "virtio-blk-pci,drive=control,serial=protect" \
		-nic "user,model=virtio-net-pci,restrict=on,hostfwd=tcp:127.0.0.1:$REMOTE_PORT-:22" \
		"$@" <&3 >"$work/console" &
	vm=$!
}

# Retry the supplied probe while the guest boots and show diagnostics on timeout.
await_guest() {
	for ((i = 0; i < 140; i++)); do
		kill -0 "$vm" || break
		if "$@" 2>/dev/null; then return; fi
		sleep 1
	done
	tail -18 "$work/console" >&2
	exit 1
}

# Run a probe through the VM's forwarded SSH port.
remote() {
	ssh -F /dev/null -o BatchMode=yes -o StrictHostKeyChecking=yes -o UserKnownHostsFile="$REMOTE_KNOWN_HOSTS" -i "$REMOTE_IDENTITY" -p "$REMOTE_PORT" "$@"
}

# Exercise the requested installer path and role against a disposable disk.
main() {
	method=${1:-local}
	role=${2:-server}
	[[ $method == local || $method == remote ]] && [[ $role == server || $role == workstation ]] || exit 2
	work=$(mktemp -d /tmp/iso-test.XXXXXXXX)
	echo "Testing $method $role in $work"
	runtime=
	vm=
	trap cleanup EXIT
	if [[ $method == remote ]]; then
		runtime=$(mktemp -d "${XDG_RUNTIME_DIR:?}/nixconfig-test.XXXXXXXX")
		export XDG_RUNTIME_DIR=$runtime
	fi
	export REMOTE_PORT=$((20000 + RANDOM)) REMOTE_IDENTITY=$work/key REMOTE_KNOWN_HOSTS=$work/known_hosts
	ssh-keygen -q -t ed25519 -N '' -f "$work/key"
	nix build --impure --out-link "$work/live" --expr 'import ./tests/iso.nix { inherit (builtins.getFlake (toString ./.)) inputs; }'
	mkdir -p "$work/repo/nixconfig/hosts/probe" "$work/share"
	cp ../setup.sh "$work/repo/"
	cp -r flake.nix flake.lock justfile modules profiles users scripts tests "$work/repo/nixconfig/"
	cd "$work/repo/nixconfig"
	cp "$work/key.pub" hosts/probe/admin.pub
	echo "$role" >hosts/probe/role
	echo '{ imports = [ ../../tests/iso-host.nix ]; }' >hosts/probe/default.nix
	git init -q -b main ..
	git add . ../setup.sh
	git -c user.name=fixture -c user.email=fixture@example.invalid commit -qm fixture
	git -C .. archive HEAD >"$work/share/source.tar"
	truncate -s 32G "$work/disk"
	truncate -s 128M "$work/control"
	mkfs.ext4 -q -L sentinel "$work/control"
	sha256sum "$work/control" >"$work/protected"
	cp "$work/live/firmware/FV/OVMF_VARS.fd" "$work/vars"
	chmod u+w "$work/vars"
	mkfifo "$work/input"
	exec 3<>"$work/input"
	iso=("$work/live/image/iso/"*.iso)
	boot -drive "file=${iso[0]},media=cdrom,readonly=on,format=raw" -boot order=d \
		-fw_cfg "name=opt/test-key,file=$work/key.pub" -virtfs "local,path=$work/share,mount_tag=cache,security_model=none,readonly=on"
	target=root@127.0.0.1
	await_guest ssh-keyscan -T 2 -t ed25519 -p "$REMOTE_PORT" 127.0.0.1 >"$REMOTE_KNOWN_HOSTS"
	remote "$target" 'set -e; mountpoint /iso; mkdir /cache; mount -t 9p -o ro,trans=virtio,version=9p2000.L cache /cache; lsblk -o NAME,SERIAL,TYPE,FSTYPE; command -v mkpasswd git'
	remote "$target" 'mkdir /protected && mount -o ro,noload /dev/disk/by-id/virtio-protect /protected'
	if just prepare-remote probe "$target" /dev/disk/by-id/virtio-protect >"$work/reject" 2>&1; then exit 1; fi
	grep -F "Disk changed or busy." "$work/reject"
	[[ ! -e hosts/probe/disk.nix && ! -e hosts/probe/hardware-configuration.nix ]]
	remote "$target" 'umount /protected'
	disk=/dev/disk/by-id/virtio-install
	just prepare-remote probe "$target" "$disk"
	git add hosts/probe
	head -c 24 /dev/urandom | base64 >"$work/password"
	if [[ $method == local ]]; then
		bash tests/iso-local.sh "$work"
	else
		{
			printf 'ERASE probe %s\n' "$disk"
			cat "$work/password" "$work/password" "$work/password" "$work/password"
		} | just install-remote probe "$target"
	fi
	remote "$target" 'sync && systemctl poweroff' || [[ $? == 255 ]]
	timeout 90 tail --pid="$vm" -f /dev/null
	wait "$vm"
	vm=
	sha256sum -c "$work/protected"
	boot
	await_guest grep -iq passphrase "$work/console"
	cat "$work/password" >&3
	await_guest ssh-keyscan -T 2 -t ed25519 -p "$REMOTE_PORT" 127.0.0.1 >"$REMOTE_KNOWN_HOSTS"
	target=piotr@127.0.0.1
	remote "$target" 'sudo -Sk cryptsetup status probe-crypt' <"$work/password" | grep -i LUKS2
	if [[ $method == local ]]; then
		remote "$target" 'cd ~/repos/github/pszponder/config/nixconfig && test -O hosts/probe/disk.nix && git diff --exit-code && git diff --cached --name-only' >"$work/staged"
		printf '%s\n' nixconfig/hosts/probe/{disk,hardware-configuration}.nix | diff - "$work/staged"
	fi
	if [[ $role == workstation ]]; then
		await_guest remote "$target" 'systemctl is-active --quiet greetd && systemctl --user is-active --quiet umbriel.service && systemctl --user is-active --quiet noctalia.service'
	else
		remote "$target" '! systemctl is-active --quiet display-manager'
	fi
	echo "$method $role ISO deployment passed"
}

main "$@"
