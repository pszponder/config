#!/usr/bin/env bash
# Test user commands against disposable files and recording stand-ins.
# Only allowlisted programs can run. No real SSH agent, updater or GUI is needed.
set -Eeuo pipefail

# Check argument boundaries and both answers to the activation prompt.
test_updates() {
	# Use a private OS marker to cover both branches on any Linux host.
	mkdir -p "$tmp/dotfiles/dots/bin"
	sed "s|/etc/NIXOS|$tmp/NIXOS|" dots/bin/update >"$tmp/dotfiles/dots/bin/update"
	bash "$tmp/dotfiles/dots/bin/update" --only 'one item'
	[[ $(<"$LOG") == 'topgrade <--only> <one item>' ]]
	: >"$tmp/NIXOS"
	mkdir -p "$tmp/nixconfig"
	: >"$tmp/nixconfig/flake.nix"
	: >"$LOG"
	if bash "$tmp/dotfiles/dots/bin/update" unexpected 2>"$tmp/error"; then exit 1; fi
	grep -q "Usage on NixOS" "$tmp/error"
	[[ ! -s $LOG ]]
	bash "$tmp/dotfiles/dots/bin/update" <<<n 2>"$tmp/prompt"
	[[ $(<"$LOG") == 'just <update>' ]]
	: >"$LOG"
	bash "$tmp/dotfiles/dots/bin/update" <<<yes 2>"$tmp/prompt"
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
	# Exercise the real key writer with a mock generator and no controlling TTY.
	mkdir -p "$tmp/fixture/bin" "$tmp/fixture/lib"
	cp dots/bin/sshkeygen "$tmp/fixture/bin/"
	cp dots/lib/logging.sh "$tmp/fixture/lib/"
	sed 's|</dev/tty|</dev/null|' dots/lib/ssh-keys.sh >"$tmp/fixture/lib/ssh-keys.sh"
	bash "$tmp/fixture/bin/sshkeygen" -d "$HOME/.ssh" -n fresh -c "test key" -A -q
	[[ $(<"$LOG") == "ssh-keygen <-t> <ed25519> <-f> <$HOME/.ssh/fresh> <-C> <test key>" ]]
	[[ $(stat -c %a "$HOME/.ssh") == 700 ]]
	[[ $(stat -c %a "$HOME/.ssh/fresh") == 600 ]]
	[[ $(stat -c %a "$HOME/.ssh/fresh.pub") == 644 ]]
	: >"$LOG"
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
	for tool in bash chmod dirname flock grep ln mkdir readlink rm sed stat cp; do
		ln -s "$(command -v "$tool")" "$tmp/bin/$tool"
	done
	cat >"$tmp/record" <<'STUB'
#!/usr/bin/env bash
# Preserve argument boundaries so tests can distinguish one path from two.
main() {
	printf '%s' "${0##*/}" >>"$LOG"
	printf ' <%s>' "$@" >>"$LOG"
	echo >>"$LOG"
	if [[ ${0##*/} == ssh-keygen ]]; then
		: >"$4"
		: >"$4.pub"
	fi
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
