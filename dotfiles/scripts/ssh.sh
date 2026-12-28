#!/usr/bin/env bash
# Create missing default and personal GitHub SSH key pairs.
# Requires OpenSSH, flock and a terminal for passphrase prompts.

set -euo pipefail

# Skip creation if either half exists, including a dangling public link.
ensure_key() {
	local key_dir=$1 key_name=$2 comment=$3
	local key_path="$key_dir/$key_name"

	# Use the same directory lock as sshkeygen.
	(
		flock -x 9
		if key_path_taken "$key_path"; then
			log_info "Skipping $key_path: a key file already exists"
			exit 0
		fi
		write_key_pair "$key_path" "$comment" ed25519
	) 9<"$key_dir"
}

# Restrict the key directories before creating the default and GitHub identities.
main() {
	local script_dir ssh_dir="$HOME/.ssh" personal_dir
	script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
	# Use checkout libraries before any user links exist.
	# shellcheck source=/dev/null
	source "$script_dir/../dots/lib/logging.sh"
	# shellcheck source=/dev/null
	source "$script_dir/../dots/lib/ssh-keys.sh"
	personal_dir="$ssh_dir/github/pszponder"

	umask 077
	mkdir -p -- "$personal_dir"
	chmod 700 -- "$ssh_dir" "$ssh_dir/github" "$personal_dir"

	ensure_key "$ssh_dir" default default
	ensure_key "$personal_dir" personal personal-github
}

main "$@"
