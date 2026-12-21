#!/usr/bin/env bash
# Test user commands against disposable files and recording stand-ins.
# Only allowlisted programs can run. No real SSH agent, updater or GUI is needed.
set -Eeuo pipefail

# Check argument boundaries and both answers to the activation prompt.
test_updates() {
	# Use a private OS marker to cover both branches on any Linux host.
	sed "s|/etc/NIXOS|$tmp/NIXOS|" dots/bin/update >"$tmp/update"
	bash "$tmp/update" --only 'one item'
	[[ $(<"$LOG") == 'topgrade <--only> <one item>' ]]
	: >"$tmp/NIXOS"
	mkdir -p "$HOME/repos/github/pszponder/config/nixconfig"
	: >"$HOME/repos/github/pszponder/config/nixconfig/flake.nix"
	: >"$LOG"
	if bash "$tmp/update" unexpected 2>"$tmp/error"; then exit 1; fi
	grep -q "Usage on NixOS" "$tmp/error"
	[[ ! -s $LOG ]]
	bash "$tmp/update" <<<n 2>"$tmp/prompt"
	[[ $(<"$LOG") == 'just <update>' ]]
	: >"$LOG"
	bash "$tmp/update" <<<yes 2>"$tmp/prompt"
	grep -q "Build and activate" "$tmp/prompt"
	[[ $(<"$LOG") == $'just <update>\njust <--yes> <switch> <fixture>' ]]
}

# Verify key path protection and launcher quoting using the recording commands.
test_helpers() {
	# Reserve one public path with a dangling link and the other with a private file.
	mkdir -p "$HOME/.ssh/github/pszponder"
	ln -s missing "$HOME/.ssh/default.pub"
	echo original >"$HOME/.ssh/github/pszponder/personal"
	: >"$LOG"
	bash scripts/bootstrap-ssh.sh >"$tmp/bootstrap"
	if bash dots/bin/sshkeygen -d "$HOME/.ssh" -n default -c test -A -q >"$tmp/error" 2>&1; then exit 1; fi
	grep -q "Refusing to overwrite" "$tmp/error"
	[[ -L $HOME/.ssh/default.pub && ! -s $LOG ]]
	[[ $(<"$HOME/.ssh/github/pszponder/personal") == original ]]
	dots/bin/files 'directory with spaces'
	[[ $(<"$LOG") == 'luciole <directory with spaces>' ]]
}

# Build an isolated command path before any helper can reach a real updater or agent.
main() {
	cd "$(dirname "$0")/.."
	tmp=$(mktemp -d)
	trap 'rm -rf -- "$tmp"' EXIT
	trap 'echo "Failed at line $LINENO" >&2' ERR
	export HOME=$tmp LOG=$tmp/log
	mkdir "$tmp/bin"
	for tool in bash chmod dirname flock grep ln mkdir readlink rm sed; do
		ln -s "$(command -v "$tool")" "$tmp/bin/$tool"
	done
	cat >"$tmp/record" <<'STUB'
#!/usr/bin/env bash
# Preserve argument boundaries so tests can distinguish one path from two.
main() {
	printf '%s' "${0##*/}" >>"$LOG"
	printf ' <%s>' "$@" >>"$LOG"
	echo >>"$LOG"
}
main "$@"
STUB
	chmod +x "$tmp/record"
	for tool in just topgrade ssh-keygen luciole; do
		ln -s "$tmp/record" "$tmp/bin/$tool"
	done
	printf '#!/bin/sh\nmain() { echo fixture; }\nmain "$@"\n' >"$tmp/bin/hostname"
	chmod +x "$tmp/bin/hostname"
	export PATH="$tmp/bin"
	test_updates
	test_helpers
	echo "Script tests passed"
}

main "$@"
