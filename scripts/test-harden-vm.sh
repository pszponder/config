#!/usr/bin/env bash
# Run from a workstation against an explicitly selected disposable VM.
set -euo pipefail
cd "$(dirname "$0")/.."
host=${1:?Pass admin@disposable-vm}
key=${2:?Pass test private key path}
port=${3:-22}
bash setup.sh harden "$host" --identity "$key" --port "$port"
args=(-F /dev/null -o ControlPath=none -p "$port" -o IdentitiesOnly=yes -i "$key" -o PreferredAuthentications=publickey)
ssh "${args[@]}" "$host" 'id -un'
if ssh "${args[@]}" "root@${host#*@}" true; then exit 1; fi
# Inspect actual offered methods without sending passwords.
log=$(ssh -vv -F /dev/null -p "$port" -o BatchMode=yes -o PubkeyAuthentication=no "$host" true 2>&1 || true)
grep -q 'Authentications that can continue: publickey[[:space:]]*$' <<<"$log"
ssh -t "${args[@]}" "$host" 'sudo bash -c "sshd -t && (ufw status verbose || firewall-cmd --list-all)"'
echo "Verified SSH policy on $host"
