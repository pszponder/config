#!/usr/bin/env bash
# Exercise maintenance commands against test fixtures.
# Run from nixconfig so the recipes resolve the test paths.
set -euo pipefail
work=$1
target=piotr@127.0.0.1
remote() {
	ssh -F /dev/null -o StrictHostKeyChecking=yes -o UserKnownHostsFile="$REMOTE_KNOWN_HOSTS" -i "$REMOTE_IDENTITY" -p "$REMOTE_PORT" "$target" "$@" </dev/null
}
activate() {
	setsid --wait just --yes "$1" probe "$target" <"$work/password"
}
initial=$(remote 'readlink -f /nix/var/nix/profiles/system')
remote 'grep -qx first /etc/test-version && touch ~/persisted'
if just --yes rollback-remote wrong "$target" >"$work/mismatch" 2>&1; then exit 1; fi
grep -F 'Expected wrong, found probe' "$work/mismatch"
sed -i 's/text = "first"/text = "second"/' hosts/probe/default.nix
just diff-remote probe "$target"
activate preview-remote
remote 'grep -qx first /etc/test-version'
activate test-remote-config
remote 'grep -qx second /etc/test-version'
[[ $(remote 'readlink -f /nix/var/nix/profiles/system') == "$initial" ]]
activate switch-remote
remote 'grep -qx second /etc/test-version'
[[ $(remote 'readlink -f /nix/var/nix/profiles/system') != "$initial" ]]
export NIX_SIGNING_KEY=$work/missing
activate rollback-remote
remote 'grep -qx first /etc/test-version && test -f ~/persisted'
[[ $(remote 'readlink -f /nix/var/nix/profiles/system') == "$initial" ]]
echo 'Remote maintenance passed'
