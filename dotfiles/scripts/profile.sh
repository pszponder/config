#!/usr/bin/env bash
# Keep the order aligned with miserc.toml.
profiles=(server workstation omarchy noctalia)
resolve_profile() {
	local config=$1 marker profile
	profile=${DOTFILES_PROFILE:-}
	if [[ -z $profile ]]; then
		for marker in "${profiles[@]}"; do
			if [[ -e $config/dotfiles/$marker ]]; then
				profile=$marker
				break
			fi
		done
	fi
	if [[ -z $profile ]]; then
		profile=server
		if grep -Eq '^ID=(omarchy|"omarchy")$' /etc/os-release 2>/dev/null; then
			profile=omarchy
		elif [[ -e /etc/dotfiles/noctalia ]]; then
			profile=noctalia
		elif [[ -e /etc/dotfiles/workstation ]]; then
			profile=workstation
		fi
	fi
	printf '%s\n' "$profile"
}
