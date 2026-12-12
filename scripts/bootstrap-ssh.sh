#!/usr/bin/env bash
# Create missing default and personal GitHub SSH key pairs.

set -euo pipefail

# @description Create an Ed25519 key pair while holding the directory lock. Skip any existing key path.
# @arg $1 string Directory containing the key pair.
# @arg $2 string Private key filename.
# @arg $3 string Key comment.
ensure_key() {
    local key_dir=$1 key_name=$2 comment=$3
    local key_path="$key_dir/$key_name"

    # Use the same directory lock as sshkeygen.
    (
        flock -x 9
        if [[ -e $key_path || -L $key_path || -e $key_path.pub || -L $key_path.pub ]]; then
            log_info "Skipping $key_path: a key file already exists"
            exit 0
        fi
        ssh-keygen -t ed25519 -f "$key_path" -C "$comment" </dev/tty
    ) 9<"$key_dir"
}

# @description Prepare the SSH directories and generate the default and personal GitHub keys.
main() {
    local script_dir ssh_dir="$HOME/.ssh" personal_dir
    script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
    source "$script_dir/../dots/lib/logging.sh"
    personal_dir="$ssh_dir/github/pszponder"

    umask 077
    mkdir -p -- "$personal_dir"
    chmod 700 -- "$ssh_dir" "$ssh_dir/github" "$personal_dir"

    ensure_key "$ssh_dir" default default
    ensure_key "$personal_dir" personal personal-github
}

main "$@"
