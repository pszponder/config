#!/usr/bin/env bash
# Keep the order aligned with miserc.toml.
profiles=(server workstation omarchy noctalia)
resolve_profile() {
	local config=$1 marker profile=${DOTFILES_PROFILE:-} origin=DOTFILES_PROFILE
	if [[ -z $profile ]]; then
		for marker in "${profiles[@]}"; do
			if [[ -e $config/dotfiles/$marker ]]; then
				profile=$marker
				origin=$config/dotfiles/$marker
				break
			fi
		done
	fi
	if [[ -z $profile ]]; then
		if grep -Eq '^ID=(omarchy|"omarchy")$' /etc/os-release 2>/dev/null; then
			profile=omarchy origin=/etc/os-release
		elif [[ -e /etc/dotfiles/noctalia ]]; then
			profile=noctalia origin=/etc/dotfiles/noctalia
		elif [[ -e /etc/dotfiles/workstation ]]; then
			profile=workstation origin=/etc/dotfiles/workstation
		else
			profile=server origin=default
		fi
	fi
	if [[ ${2:-} == describe ]]; then
		local role=workstation desktop=none
		case $profile in
		server) role=server ;;
		workstation) ;;
		noctalia | omarchy) desktop=$profile ;;
		*) role=unknown desktop=unknown ;;
		esac
		printf 'Profile: %s\nRole: %s\nDesktop: %s\nSource: %s\n' "$profile" "$role" "$desktop" "$origin"
	else
		printf '%s\n' "$profile"
	fi
}

# Read trust without implicitly accepting a configuration.
mise_trusted() {
	local status
	status=$("$1" -C "$2" trust --show) || return
	grep -Fxq -e "$2: trusted" -e "~${2#"$HOME"}: trusted" <<<"$status"
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
	resolve_profile "${XDG_CONFIG_HOME:-$HOME/.config}" describe
fi
