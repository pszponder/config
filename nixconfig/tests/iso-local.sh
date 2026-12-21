#!/usr/bin/env bash
# Prepare local installation artifacts for the ISO test guest.
# The ISO harness supplies a temporary workspace and share.
set -euo pipefail

# Connect to the ISO guest using the test key and the harness's pinned host keys.
guest() {
	ssh -F /dev/null -o StrictHostKeyChecking=yes -o UserKnownHostsFile="$REMOTE_KNOWN_HOSTS" -i "$REMOTE_IDENTITY" -p "$REMOTE_PORT" "$@"
}

# Wait for the expected installer prompt while the SSH process is still alive.
prompt() {
	for ((i = 0; i < 400; i++)); do
		if grep -Fq "$1" "$work/install"; then return; fi
		kill -0 "$pid" || break
		sleep 1
	done
	tr '\r' '\n' <"$work/install" | grep -Ei 'error:|warning:|signature|failed|cannot|refusing' | tail -20 >&2
	exit 1
}

# Drive the menu up to the erase prompt so both cancellation and approval can be tested.
run_installer() {
	: >"$work/install"
	# shellcheck disable=SC2016
	guest -tt root@127.0.0.1 'cd /tmp/source/nixconfig && export NIXOS_INSTALL_CACHE=/cache/cache NIX_CONFIG="trusted-public-keys = $(cat /cache/key.pub)" && bash install.sh' <&4 >"$work/install" 2>&1 &
	pid=$!
	prompt 'Host (number'
	printf '1\n' >&4
	prompt 'Disk (number'
	grep -Fq '1) /dev/disk/by-id/virtio-install ' "$work/install"
	printf '1\n' >&4
	prompt 'Erase /dev/vda?'
}

# Seed the signed cache, verify cancellation leaves the disk intact, then test installation.
main() {
	work=$1
	nix key generate-secret --key-name iso-test-1 >"$work/signing"
	nix key convert-secret-to-public <"$work/signing" >"$work/share/key.pub"
	nix build --out-link "$work/disko" .#nixosConfigurations.probe.config.system.build.diskoScript
	nix build --out-link "$work/system" .#nixosConfigurations.probe.config.system.build.toplevel
	nix copy --to "file://$work/share/cache?compression=none&secret-key=$work/signing" "$(readlink "$work/disko")" "$(readlink "$work/system")" >"$work/copy" 2>&1 || {
		tail "$work/copy"
		exit 1
	}
	echo "Signed cache ready"
	guest root@127.0.0.1 'bash -se' <<'SETUP'
mkdir /tmp/source
cd /tmp/source
tar -xf /cache/source.tar
git init -q -b main
git add .
git -c user.name=fixture -c user.email=fixture@example.invalid commit -qm fixture
SETUP
	mkfifo "$work/menu"
	exec 4<>"$work/menu"
	run_installer
	printf '\n' >&4
	if wait "$pid"; then exit 1; fi
	grep -F 'Cancelled. No disk changes.' "$work/install"
	[[ $(du -B1 "$work/disk" | cut -f1) == 0 ]]
	sha256sum -c "$work/protected"
	run_installer
	printf 'y\n' >&4
	prompt 'Passphrase:'
	cat "$work/password" >&4
	prompt 'Confirm passphrase:'
	cat "$work/password" >&4
	wait "$pid" || {
		tr '\r' '\n' <"$work/install" | grep -Ei 'error:|warning:|signature|failed|cannot|refusing' | tail -20
		exit 1
	}
	grep -F 'Installed probe.' "$work/install"
	# shellcheck disable=SC2016
	guest root@127.0.0.1 'cd /tmp/source && git diff --exit-code && test -z "$(git status --porcelain)"'
}

main "$@"
