#!/usr/bin/env bash
# Test remote deployment with a disposable guest.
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
	qemu-system-x86_64 -enable-kvm -cpu host -m 7168 -smp 2 -no-reboot -display none -monitor none -serial stdio \
		-drive "if=pflash,format=raw,readonly=on,file=$work/live/firmware/FV/OVMF_CODE.fd" \
		-drive "if=pflash,format=raw,file=$work/vars" \
		-drive "file=$work/disk,format=raw,if=none,id=test" -device "virtio-blk-pci,drive=test,serial=phase4" \
		-nic "user,model=virtio-net-pci,restrict=on,hostfwd=tcp:127.0.0.1:$REMOTE_PORT-:22" \
		"$@" <&3 >"$work/console" &
	vm=$!
}

# Retry the supplied probe while the guest boots and show diagnostics on timeout.
await_guest() {
	for ((i = 0; i < 100; i++)); do
		kill -0 "$vm" || break
		if "$@" 2>/dev/null; then return; fi
		sleep 1
	done
	tail -20 "$work/console" >&2
	exit 1
}

# Construct a disposable host checkout and test the transition into the live installer.
main() {
	work=$(mktemp -d /tmp/deploy-test.XXXXXXXX)
	runtime=
	vm=
	trap cleanup EXIT
	runtime=$(mktemp -d "${XDG_RUNTIME_DIR:?}/nixconfig-test.XXXXXXXX")
	export XDG_RUNTIME_DIR=$runtime REMOTE_PORT=$((20000 + RANDOM)) REMOTE_IDENTITY=$work/key REMOTE_KNOWN_HOSTS=$work/known_hosts
	ssh-keygen -q -t ed25519 -N '' -f "$work/key"
	# Start a Linux guest with kexec-tools and the controller's public key.
	nix build --impure --out-link "$work/live" --expr 'import ./tests/live.nix { inherit (builtins.getFlake (toString ./.)) inputs; }'
	mkdir "$work/repo"
	cp -r flake.nix flake.lock justfile modules profiles users scripts tests "$work/repo"
	cd "$work/repo"
	mkdir -p hosts/probe
	nix key generate-secret --key-name probe-1 >"$work/signing.key"
	nix key convert-secret-to-public <"$work/signing.key" >hosts/probe/deploy.pub
	cp "$work/key.pub" hosts/probe/admin.pub
	cat >hosts/probe/default.nix <<'HOST'
{
  imports = [ ../../profiles/server.nix ];
  system.stateVersion = "26.11";
  nix.settings.extra-trusted-public-keys = [ (builtins.replaceStrings [ "\n" ] [ "" ] (builtins.readFile ./deploy.pub)) ];
  environment.etc."test-version".text = "first";
  users.users.piotr.openssh.authorizedKeys.keyFiles = [ ./admin.pub ];
  boot.kernelParams = [ "console=ttyS0" ];
  nixpkgs.flake.setFlakeRegistry = false;
  nixpkgs.flake.setNixPath = false;
}
HOST
	truncate -s 12G "$work/disk"
	cp "$work/live/firmware/FV/OVMF_VARS.fd" "$work/vars"
	chmod u+w "$work/vars"
	mkfifo "$work/input"
	exec 3<>"$work/input"
	boot -kernel "$work/live/installer/bzImage" -initrd "$work/live/installer/initrd.gz" -append "$(cat "$work/live/cmdline")" -fw_cfg "name=opt/test-key,file=$work/key.pub"
	target=root@127.0.0.1
	await_guest ssh-keyscan -T 2 -t ed25519 -p "$REMOTE_PORT" 127.0.0.1 >"$REMOTE_KNOWN_HOSTS"
	bash scripts/remote.sh inspect probe "$target"
	printf 'BOOT probe %s\n' "$target" | bash scripts/remote.sh boot probe "$target"
	await_guest bash scripts/remote.sh inspect probe "$target"
	echo 'Kexec reached authenticated installer'
	bash tests/deploy-install.sh "$work" "$target"
	timeout 60 tail --pid="$vm" -f /dev/null
	wait "$vm"
	vm=
	boot
	await_guest grep -iq passphrase "$work/console"
	cat "$work/luks" >&3
	await_guest ssh-keyscan -T 2 -t ed25519 -p "$REMOTE_PORT" 127.0.0.1 >"$work/installed"
	ssh -F /dev/null -o StrictHostKeyChecking=yes -o UserKnownHostsFile="$work/installed" -i "$work/key" -p "$REMOTE_PORT" piotr@127.0.0.1 'test "$(hostname)" = probe && sudo -Sk cryptsetup status probe-crypt' <"$work/password" | grep -i LUKS2
	export REMOTE_KNOWN_HOSTS=$work/installed NIX_SIGNING_KEY=$work/signing.key
	bash tests/maintain.sh "$work"
	echo 'Remote deployment passed'
}

main "$@"
