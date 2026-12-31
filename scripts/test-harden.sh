#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME=$tmp
bash setup.sh harden --help | grep -q identity
bash setup.sh harden --dry-run | grep -q 'public keys'
bash setup.sh harden admin@example.invalid --port 2222 --allow-from 192.0.2.0/24 --dry-run | grep -q '192.0.2.0/24'
[[ -z $(ls -A "$tmp") ]]
for arg in '--port 65536' '--port -1' '--allow-from invalid' '--unknown'; do
	read -ra args <<<"$arg"
	if bash setup.sh harden admin@example.invalid "${args[@]}" --dry-run 2>/dev/null; then exit 1; fi
done
source scripts/harden.sh
ssh-keygen -q -t ed25519 -N '' -f "$tmp/key"
for _ in 1 2; do
	printf '2\n%s\ny\n' "$(cat "$tmp/key.pub")" | authorize
done
[[ $(grep -c '^ssh-' "$tmp/.ssh/authorized_keys") == 1 ]]
[[ $(stat -c %a "$tmp/.ssh/authorized_keys") == 600 ]]
fragment=$tmp/dropin
sed -n "/^PubkeyAuthentication yes$/,/^PermitEmptyPasswords no$/p" scripts/harden.sh >"$fragment"
sshd() { tr '[:upper:]' '[:lower:]' <"$fragment"; }
check_policy
sshd() { cat "$fragment"; }
check_policy
sshd() { echo 'passwordauthentication yes'; }
if (check_policy) 2>/dev/null; then exit 1; fi
backend=ufw
port=2222
network=192.0.2.0/24
ufw() { echo "$*"; }
systemctl() { :; }
firewall >"$tmp/calls"
grep -qx 'allow from 192.0.2.0/24 to any port 2222 proto tcp' "$tmp/calls"
[[ $(sed -n '5p' "$tmp/calls") == '--force enable' ]]
# Exercise rollback against temporary state only. Never call real system services.
state=$tmp/state
backup=$state/run.test
mkdir -p "$backup"
echo "$backup" >"$state/pending"
echo ssh >"$backup/service"
echo ufw >"$backup/backend"
touch "$backup/inactive"
tar() { echo "archive $*"; }
systemctl() { echo "service $*"; }
restore >"$tmp/restore"
grep -qx 'service reload ssh' "$tmp/restore"
grep -qx -- '--force disable' "$tmp/restore"
[[ ! -e $fragment && ! -e $state/pending && -f $backup/restored ]]
echo "Hardening checks passed"
