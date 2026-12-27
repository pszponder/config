#!/usr/bin/env bash
# Inspect or activate a remote NixOS configuration.
# Requires a trusted SSH host key and noninteractive access as piotr.
set -euo pipefail
umask 077

# Stop immediately and send the failure reason to stderr.
die() {
	echo "$*" >&2
	exit 1
}

# Keep stdin available for local prompts while inspecting the remote machine.
remote() {
	# shellcheck disable=SC2029
	ssh "${opts[@]}" "$target" "$@" </dev/null
}

# Recheck the remote hostname before trusting or activating a system path.
check_host() {
	local actual
	actual=$(remote 'test -e /etc/NIXOS && hostname')
	[[ $actual == "$host" ]] || die "Expected $host, found $actual on $target."
}

# Let the controller collect the sudo password for the selected target.
rebuild() {
	nixos-rebuild "$@" --no-reexec --target-host "$target" --sudo --ask-sudo-password
}

# Share the verified SSH options with Nix transfers and reject ambiguous paths.
configure_connection() {
	# Use the same verified connection for inspection, store transfers and activation.
	opts=(-o BatchMode=yes -o StrictHostKeyChecking=yes -o ControlPath=none -o ConnectTimeout=10)
	if [[ -n ${REMOTE_PORT:-} ]]; then
		[[ $REMOTE_PORT =~ ^[1-9][0-9]{0,4}$ && $REMOTE_PORT -le 65535 ]] || die "Invalid SSH port."
		opts+=(-p "$REMOTE_PORT")
	fi
	if [[ -n ${REMOTE_IDENTITY:-} ]]; then opts+=(-i "$REMOTE_IDENTITY" -o IdentitiesOnly=yes); fi
	if [[ -n ${REMOTE_KNOWN_HOSTS:-} ]]; then opts+=(-o "UserKnownHostsFile=$REMOTE_KNOWN_HOSTS"); fi
	# Nix splits NIX_SSHOPTS at whitespace.
	for option in "${opts[@]}"; do
		[[ $option =~ ^[a-zA-Z0-9_./=:+-]+$ ]] || die "Use simple SSH paths or configure a host alias in ~/.ssh/config."
	done
	export NIX_SSHOPTS="${opts[*]}"
}

# Compare store closures locally when available, otherwise compare sorted path lists.
compare_systems() {
	current=$(remote 'readlink -f /run/current-system')
	[[ $current =~ ^/nix/store/[a-z0-9]{32}-[a-zA-Z0-9.+_-]+$ ]] || die "Unexpected remote system path."
	if [[ -d $current ]]; then
		nix store diff-closures "$current" "$system"
	else
		# Avoid importing unknown remote paths into the controller's store.
		remote 'nix-store --query --requisites /run/current-system' | LC_ALL=C sort >"$work/current"
		nix-store --query --requisites "$system" | LC_ALL=C sort >"$work/proposed"
		diff -U0 --label "$host (running)" --label "$host (proposed)" "$work/current" "$work/proposed" || [[ $? == 1 ]]
	fi
}

# Validate the host before building, copying or activating its configuration.
main() {
	action=${1:?Missing maintenance action}
	host=${2:?Missing configuration name}
	target=${3:-piotr@$host}
	[[ $host =~ ^[a-zA-Z0-9][a-zA-Z0-9_-]*$ && $target =~ ^piotr@[a-zA-Z0-9][a-zA-Z0-9.-]*$ ]] || die "Expected HOST and optionally piotr@hostname or piotr@IPv4."
	case "$action" in diff | preview | test | switch | rollback) ;; *) die "Unknown action." ;; esac

	configure_connection
	check_host
	echo "Remote $action for $host on $target"
	if [[ $action == rollback ]]; then
		rebuild switch --rollback
		exit
	fi

	work=$(mktemp -d /tmp/nixos-maintain.XXXXXXXX)
	trap 'rm -rf "$work"' EXIT
	config=".#nixosConfigurations.$host.config"
	if [[ $action != diff ]]; then
		nix eval --no-write-lock-file --json "$config" --apply 'c: { inherit (c.networking) hostName; inherit (c.machine) remoteAccess; }' |
			jq -e --arg host "$host" '.hostName == $host and .remoteAccess' >/dev/null || die "Refusing activation without matching hostname and remote access."
	fi
	if command -v rom >/dev/null 2>&1; then
		rom build "$config.system.build.toplevel" -- --no-write-lock-file --out-link "$work/system"
	else
		nix build --no-write-lock-file --out-link "$work/system" "$config.system.build.toplevel"
	fi
	system=$(readlink -f "$work/system")
	check_host
	if [[ $action == diff ]]; then
		compare_systems
		exit
	fi
	missing=$(remote "nix-store --check-validity --print-invalid $system")
	if [[ -n $missing ]]; then
		[[ $missing == "$system" ]] || die "Unexpected response from the remote Nix store."
		bash scripts/copy-signed.sh "$target" "$system" "${NIX_SIGNING_KEY:-$HOME/.config/nix/deploy-1.sec}"
	fi
	check_host
	if [[ $action == preview ]]; then action=dry-activate; fi
	rebuild "$action" --store-path "$system"
}

main "$@"
