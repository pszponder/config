#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
# shellcheck source=/dev/null
source dotfiles/dots/lib/ssh-keys.sh
target=$1
shift
[[ $target =~ ^[a-zA-Z_][a-zA-Z0-9_-]*@[a-zA-Z0-9][a-zA-Z0-9.:-]*$ ]] || {
	echo "Expected user@host" >&2
	exit 2
}
identity='' network='' dry=no
ssh_args=(-F /dev/null -o ControlPath=none -o ForwardAgent=no -o ClearAllForwardings=yes)
while (($#)); do
	case $1 in
	--identity)
		identity=${2:?Missing identity}
		shift
		;;
	--port)
		[[ ${2:-} =~ ^[1-9][0-9]{0,4}$ && $2 -le 65535 ]] || exit 2
		ssh_args+=(-p "$2")
		shift
		;;
	--allow-from)
		network=${2:?Missing network}
		[[ $network =~ ^[a-fA-F0-9.:]+/[0-9]+$ ]] || exit 2
		shift
		;;
	--dry-run) dry=yes ;;
	--help | -h) exec bash scripts/harden.sh --help ;;
	*)
		echo "Unknown argument $1" >&2
		exit 2
		;;
	esac
	shift
done
if [[ $dry == yes ]]; then
	echo "Would verify $target, provision or select a local key, test key login, apply and confirm over fresh connections. No connection made."
	exec bash scripts/harden.sh --dry-run ${network:+--allow-from "$network"}
fi
ask() {
	local reply
	read -rp "$1 [y/N] " reply
	[[ $reply == [yY] ]]
}
# Callers pass a complete remote command with validated arguments.
# shellcheck disable=SC2029
remote() { ssh "${ssh_args[@]}" "$target" "$@"; }
if [[ -n $identity ]]; then ssh_args+=(-i "$identity"); fi
ssh -t "${ssh_args[@]}" "$target" 'test "$(id -u)" != 0 && test -d /run/systemd/system && grep -Eq "^ID=(ubuntu|debian|fedora|arch)$" /etc/os-release && sudo -v'
if [[ -z $identity ]]; then
	read -rp "1 existing key, 2 generate Ed25519, 3 use current SSH access [1] " choice
	case ${choice:-1} in
	1)
		read -erp "Private key path " identity
		identity=${identity/#\~/$HOME}
		[[ -n $identity ]]
		ssh_args+=(-i "$identity")
		;;
	2)
		umask 077
		mkdir -p "$HOME/.ssh/servers"
		read -rp "Key name [${target#*@}] " name
		name=${name:-${target#*@}}
		[[ $name =~ ^[a-zA-Z0-9][a-zA-Z0-9_.:-]*$ ]]
		identity=$HOME/.ssh/servers/$name
		ssh_args+=(-i "$identity")
		(
			flock -x 9
			if key_path_taken "$identity"; then
				echo "Key path occupied" >&2
				exit 1
			fi
			write_key_pair "$identity" "$target from $(hostname)" ed25519
		) 9<"$HOME/.ssh/servers"
		;;
	3) ;;
	*) exit 2 ;;
	esac
fi
if [[ -n $identity ]]; then
	[[ -f $identity && -f $identity.pub ]] || {
		echo "Need private key and matching .pub file" >&2
		exit 1
	}
	pub=$(ssh-keygen -y -f "$identity")
	read -r type blob _ <<<"$pub"
	read -r public_type public_blob _ <"$identity.pub"
	[[ $type == "$public_type" && $blob == "$public_blob" ]]
	ssh-keygen -lf "$identity.pub"
	ask "Authorize this key on $target?" || exit 1
	# Expand the key fields only on the server after reading stdin.
	# shellcheck disable=SC2016
	printf '%s %s\n' "$type" "$blob" | remote 'umask 077; mkdir -p ~/.ssh && cd ~/.ssh && chmod 700 . && touch authorized_keys && chmod 600 authorized_keys && read -r type blob && { grep -Fq " $blob" authorized_keys || printf "\n%s %s\n" "$type" "$blob" >>authorized_keys; }'
	ssh_args=(-o IdentitiesOnly=yes "${ssh_args[@]}")
fi
ssh_args+=(-o PreferredAuthentications=publickey -o PasswordAuthentication=no -o KbdInteractiveAuthentication=no)
dir=$(remote 'mktemp -d /tmp/server-setup.XXXXXXXX')
[[ $dir =~ ^/tmp/server-setup\.[a-zA-Z0-9]+$ ]]
trap 'remote "unlink $dir/harden.sh && rmdir $dir" || true' EXIT
remote "cat >$dir/harden.sh" <scripts/harden.sh
ssh -t "${ssh_args[@]}" "$target" "bash $dir/harden.sh --provisioned ${network:+--allow-from $network}"
ssh -t "${ssh_args[@]}" "$target" "bash $dir/harden.sh --confirm"
printf 'Connect with '
printf '%q ' ssh "${ssh_args[@]}" "$target"
echo
if ask "Run server dotfiles from ~/repos/github/pszponder/config (clone GitHub main if missing)?"; then
	ssh -t "${ssh_args[@]}" "$target" 'set -e; repo=$HOME/repos/github/pszponder/config; if [ ! -e "$repo" ]; then git clone https://github.com/pszponder/config.git "$repo"; fi; cd "$repo"; bash setup.sh dots --role server'
fi
