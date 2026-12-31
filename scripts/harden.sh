#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
state=/var/lib/config-harden
fragment=/etc/ssh/sshd_config.d/00-config-harden.conf
die() {
	echo "$*" >&2
	exit 1
}
ask() {
	local reply
	read -rp "$1 [y/N] " reply
	[[ $reply == [yY] ]]
}

# Root operations run under a single lock, including the timer callback.
restore() {
	local backup
	backup=$(cat "$state/pending")
	# Restore only files owned or modified by this transaction.
	rm -f "$fragment"
	if [[ -f $backup/new-zone ]]; then rm -f "/etc/firewalld/zones/$(cat "$backup/new-zone").xml"; fi
	tar --selinux -C / -xpf "$backup/config.tar"
	systemctl reload "$(cat "$backup/service")"
	case $(cat "$backup/backend") in
	ufw)
		if [[ -f $backup/inactive ]]; then ufw --force disable; else
			ufw --force enable
			ufw reload
		fi
		;;
	firewalld)
		if systemctl is-active --quiet firewalld; then firewall-cmd --reload; fi
		if [[ -f $backup/inactive ]]; then systemctl stop firewalld; fi
		;;
	esac
	if [[ -f $backup/disabled ]]; then systemctl disable "$(cat "$backup/backend")"; fi
	mv "$state/pending" "$backup/restored"
	echo "Restored $backup"
}

check_policy() {
	local effective line
	effective=$(sshd -T)
	while read -r line; do
		grep -Fiqx "$line" <<<"$effective" || die "Ineffective SSH setting $line"
	done <"$fragment"
}

snapshot() {
	case $1 in
	ufw)
		systemctl is-enabled --quiet ufw
		grep -qx ENABLED=yes /etc/ufw/ufw.conf
		local status
		status=$(ufw status verbose)
		grep -qx "Status: active" <<<"$status" || die "Inactive UFW"
		echo "$status"
		sha256sum /etc/ufw/user{,6}.rules /etc/default/ufw
		;;
	firewalld)
		systemctl is-enabled --quiet firewalld
		firewall-cmd --list-all
		firewall-cmd --permanent --list-all
		;;
	esac
}
verify() {
	local backend
	backend=$(cat "$1/backend")
	snapshot "$backend" | diff -u "$1/firewall" -
}
firewall() {
	local service mode source family
	if [[ $backend == ufw ]]; then
		ufw default deny incoming
		ufw default deny routed
		ufw default allow outgoing
		ufw allow from "${network:-any}" to any port "$port" proto tcp
		ufw --force enable
		systemctl enable ufw
		ufw status verbose
		return
	fi
	if [[ -f $backup/inactive ]]; then systemctl enable --now firewalld; fi
	zone=$(firewall-cmd --get-default-zone)
	[[ $zone == public || $zone == FedoraServer ]] || die "Unexpected default zone"
	[[ $(firewall-cmd --get-active-zones | grep -v '^ ' | cut -d' ' -f1) == "$zone" ]] || die "Expected one active default zone"
	local runtime permanent
	runtime=$(firewall-cmd --zone="$zone" --list-all)
	permanent=$(firewall-cmd --permanent --zone="$zone" --list-all)
	diff -u <(sed '1d;/^ *interfaces:/d' <<<"$runtime") <(sed '1d;/^ *interfaces:/d' <<<"$permanent") || die "Review runtime-only firewall changes first"
	systemctl enable firewalld
	if [[ ! -e /etc/firewalld/zones/$zone.xml ]]; then echo "$zone" >"$backup/new-zone"; fi
	for mode in runtime permanent; do
		local args=(--zone="$zone")
		if [[ $mode == permanent ]]; then args+=(--permanent); fi
		local details services
		details=$(firewall-cmd "${args[@]}" --list-all)
		echo "$details"
		grep -Eq 'target: (default|DROP|REJECT)$' <<<"$details" || die "Unexpected zone target"
		if grep -Eq '^ +(ports|sources|protocols|source-ports|forward-ports): +[^ ]|^ +rule ' <<<"$details"; then die "Custom zone rules require manual review"; fi
		services=$(firewall-cmd "${args[@]}" --list-services)
		for service in $services; do
			case $service in ssh | cockpit | dhcpv6-client | mdns) ;; *) die "Unexpected service $service" ;; esac
		done
		if [[ -n $network ]]; then
			family=ipv4
			if [[ $network == *:* ]]; then family=ipv6; fi
			source="rule family=$family source address=$network port port=$port protocol=tcp accept"
			firewall-cmd "${args[@]}" --add-rich-rule="$source"
		else
			firewall-cmd "${args[@]}" --add-port="$port/tcp"
		fi
		for service in $services; do
			[[ $service == dhcpv6-client ]] || firewall-cmd "${args[@]}" --remove-service="$service"
		done
	done
}

apply_policy() {
	local connection=$1 network=$2 service port config backend backup zone peer current unit
	read -r peer _ _ current <<<"$connection"
	[[ $peer && $current ]] || die "Run from an SSH session"
	if [[ -n $network ]]; then
		python3 -c 'import ipaddress as i,sys; sys.exit(i.ip_address(sys.argv[1]) not in i.ip_network(sys.argv[2]))' "$peer" "$network" || die "Invalid network or current client excluded"
	fi
	service=ssh
	if ! systemctl is-active --quiet ssh.service; then service=sshd; fi
	systemctl is-active --quiet "$service.service" || die "Expected active SSH service"
	sshd -t
	config=$(sshd -T)
	port=$(awk 'tolower($1)=="port"{print $2}' <<<"$config")
	[[ $port == "$current" ]] || die "Ambiguous or unexpected SSH port"
	if grep -Eiq '^[[:space:]]*(Match[[:space:]]|AuthenticationMethods[[:space:]]+.*(keyboard|password|,))' /etc/ssh/sshd_config /etc/ssh/sshd_config.d/*.conf 2>/dev/null; then die "Review SSH Match or MFA settings first"; fi
	[[ -d /etc/ssh/sshd_config.d && ! -L $fragment ]] || die "Need standard SSH drop-ins"
	if [[ -e $fragment ]]; then
		[[ -f $state/applied && $(cat "$state/applied") == "$port $network" ]] || die "Existing policy requires manual review"
		check_policy
		verify "$(cat "$state/applied-dir")"
		echo "Already configured"
		return
	fi
	for unit in nftables iptables ip6tables docker; do
		if systemctl is-active --quiet "$unit"; then die "Review existing $unit configuration first"; fi
	done
	backend=ufw
	if systemctl is-active --quiet firewalld || { [[ $ID == fedora ]] && ! command -v ufw >/dev/null; }; then backend=firewalld; fi
	if [[ $backend == ufw ]]; then
		if systemctl is-enabled --quiet firewalld 2>/dev/null; then die "Review enabled firewalld first"; fi
		if ! command -v ufw >/dev/null; then
			case $ID in
			ubuntu | debian)
				apt-get update
				apt-get install -y ufw
				;;
			arch) pacman -S --needed ufw ;;
			esac
		fi
		grep -qx IPV6=yes /etc/default/ufw || die "Enable IPv6 in UFW first"
		local added
		added=$(ufw show added)
		! grep -q "^ufw " <<<"$added" || die "Review existing UFW rules first"
	else
		if command -v ufw >/dev/null; then die "Multiple firewall managers installed"; fi
		command -v firewall-cmd >/dev/null || dnf install -y firewalld
	fi
	backup=$(mktemp -d "$state/run.XXXXXXXX")
	echo "Backup $backup"
	local files=()
	if [[ $backend == ufw ]]; then
		files+=(etc/ufw etc/default/ufw)
		local status
		status=$(ufw status)
		if [[ $status == "Status: inactive" ]]; then touch "$backup/inactive"; fi
	else
		files+=(etc/firewalld)
		if ! systemctl is-active --quiet firewalld; then touch "$backup/inactive"; fi
	fi
	tar --selinux -C / -cpf "$backup/config.tar" "${files[@]}"
	if ! systemctl is-enabled --quiet "$backend"; then touch "$backup/disabled"; fi
	echo "$backend" >"$backup/backend"
	echo "$service" >"$backup/service"
	echo "$connection" >"$backup/session"
	cp "$0" "$backup/rollback"
	unit=config-harden-${backup##*.}
	echo "$unit" >"$backup/unit"
	systemd-run --unit="$unit" --on-active=5m /bin/bash "$backup/rollback" --root rollback
	echo "$backup" >"$state/pending"
	trap 'if [[ -f $state/pending ]]; then restore; fi' EXIT
	cat >"$fragment" <<'POLICY'
PubkeyAuthentication yes
AuthenticationMethods publickey
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin no
PermitEmptyPasswords no
POLICY
	if command -v restorecon >/dev/null; then restorecon "$fragment"; fi
	sshd -t
	check_policy
	firewall
	systemctl reload "$service"
	echo "$port $network" >"$backup/policy"
	snapshot "$backend" >"$backup/firewall"
	echo "Within five minutes run bash setup.sh harden --confirm from a NEW key-only SSH connection. Do not reboot."
	trap - EXIT
}

root_main() {
	((EUID == 0)) || die "Requires sudo"
	export PATH=/usr/sbin:/usr/bin:/sbin:/bin
	umask 077
	mkdir -p "$state"
	exec 9>"$state/lock"
	flock 9
	case $1 in
	rollback) if [[ -f $state/pending && $(cat "$state/pending")/rollback == "$0" ]]; then restore; fi ;;
	confirm)
		if [[ ! -f $state/pending && -f $state/applied-dir ]]; then
			check_policy
			verify "$(cat "$state/applied-dir")"
			return
		fi
		[[ -f $state/pending ]] || die "No pending transaction"
		local backup unit
		backup=$(cat "$state/pending")
		unit=$(cat "$backup/unit")
		[[ -n $2 && $2 != "$(cat "$backup/session")" ]] || die "Open a new SSH connection"
		systemctl is-active --quiet "$unit.timer" || die "Confirmation expired"
		check_policy
		verify "$backup"
		echo "$backup" >"$state/applied-dir"
		mv "$backup/policy" "$state/applied"
		mv "$state/pending" "$backup/confirmed"
		systemctl stop "$unit.timer"
		echo "Hardening confirmed"
		;;
	apply)
		[[ ! -e $state/pending ]] || die "Pending transaction"
		apply_policy "$2" "$3"
		;;
	*) exit 2 ;;
	esac
}

authorize() {
	local choice user keys key type blob
	read -rp "1 existing authorized keys, 2 paste public key, 3 import GitHub keys [1] " choice
	case ${choice:-1} in
	1) return ;;
	2) read -rp "Public key " keys ;;
	3)
		read -rp "GitHub username " user
		[[ $user =~ ^[a-zA-Z0-9-]+$ ]]
		keys=$(curl -fsS "https://github.com/$user.keys")
		;;
	*) exit 2 ;;
	esac
	umask 077
	mkdir -p "$HOME/.ssh"
	chmod 700 "$HOME/.ssh"
	local file=$HOME/.ssh/authorized_keys
	while read -r key <&3; do
		read -r type blob _ <<<"$key"
		[[ $type == ssh-* || $type == ecdsa-* || $type == sk-* ]] || die "Invalid key"
		ssh-keygen -lf - <<<"$type $blob"
		if ask "Authorize this fingerprint?"; then
			touch "$file"
			chmod 600 "$file"
			grep -Fq " $blob" "$file" || printf '\n%s %s\n' "$type" "$blob" >>"$file"
		fi
	done 3<<<"$keys"
}

main() {
	local dry=no provisioned=no network=''
	while (($#)); do
		case $1 in
		--help | -h)
			echo "bash setup.sh harden [user@host [--identity PATH] [--port PORT]] [--allow-from CIDR] [--dry-run] | --confirm"
			return
			;;
		--dry-run) dry=yes ;;
		--allow-from)
			network=${2:?Missing CIDR}
			[[ $network =~ ^[a-fA-F0-9.:]+/[0-9]+$ ]] || die "Expected CIDR"
			shift
			;;
		--provisioned) provisioned=yes ;;
		--confirm)
			(($# == 1)) && [[ $dry == no ]] || exit 2
			exec sudo bash "$0" --root confirm "${SSH_CONNECTION:-}"
			;;
		*) die "Unknown option $1" ;;
		esac
		shift
	done
	echo "Require public keys, disable password and root SSH, install firewall if needed, allow only SSH from ${network:-anywhere} (remove default Cockpit and mDNS allowances)."
	if [[ $dry == yes ]]; then return; fi
	supported
	((EUID != 0)) && [[ -n ${SSH_CONNECTION:-} && -d /run/systemd/system ]] || die "Use SSH as a regular sudo administrator on systemd"
	sudo -v
	if [[ $provisioned == no ]]; then
		authorize
		ask "Verified public-key login and sudo in another session for every required administrator?" || exit 1
	fi
	ask "Have recovery access and ready to apply?" || exit 1
	exec sudo bash "$0" --root apply "$SSH_CONNECTION" "$network"
}
if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
	# shellcheck source=/dev/null
	source /etc/os-release
	supported() {
		case $ID in ubuntu | debian | fedora | arch) ;; *) die "Unsupported distribution" ;; esac
	}
	if [[ ${1:-} == --root ]]; then
		shift
		supported
		root_main "$@"
	else main "$@"; fi
fi
