#!/usr/bin/env bash
# Read the account password from stdin. Only the yescrypt hash crosses SSH.
# Source from the installation scripts on a system with mkpasswd.

# Emit a chpasswd record only when mkpasswd returns a yescrypt hash.
account_record() {
	local hash
	hash=$(mkpasswd --method=yescrypt --stdin) || return 1
	[[ $hash == \$y\$* ]] || return 1
	printf 'piotr:%s\n' "$hash"
}

# The dedicated initrd identity is embedded in the unencrypted boot image.
create_unlock_identity() {
	local dir=$1/etc/secrets/initrd
	install -d -m 0700 "$dir"
	ssh-keygen -q -t ed25519 -N '' -C initrd -f "$dir/ssh_host_ed25519_key"
	ssh-keygen -lf "$dir/ssh_host_ed25519_key.pub"
}
