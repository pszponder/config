#!/usr/bin/env bash
# Inspect the current user's installation without applying files or launching apps.
# Run from the checkout that should own the installed links.
set -eu

# Collect all installation problems so one run reports every failing check.
missing() {
	echo "FAIL: $*" >&2
	((failures += 1))
}

# Require a real symlink whose target belongs to this checkout.
link() {
	[[ -L $1 && $1 -ef $dots/$2 ]] || missing "$1 should link to $dots/$2"
}

# Determine which links to check from the active profile without loading user settings.
main() {
	dots=$(cd "$(dirname "$0")/../dots" && pwd)
	config=${XDG_CONFIG_HOME:-$HOME/.config}
	failures=0

	# shellcheck source=/dev/null
	source "$dots/../scripts/profile.sh"
	profile=$(resolve_profile "$config")
	echo "Checking installed profile: $profile"
	for tool in mise git ssh-keygen flock; do
		command -v "$tool" >/dev/null || missing "$tool is absent from PATH"
	done
	if mise_trusted mise "${dots%/dots}"; then
		echo "Mise configuration trusted"
	else
		missing "Check mise trust for ${dots%/dots}"
	fi
	local hooks hook
	if hooks=$(git -C "$dots/../.." rev-parse --path-format=absolute --git-path hooks); then
		for hook in pre-commit pre-push; do
			[[ -f $hooks/$hook && -x $hooks/$hook ]] || missing "Missing executable $hooks/$hook"
		done
	else
		missing "Cannot locate Git hooks"
	fi
	for file in git/config mise/config.toml shell/env.sh shell/functions.sh fish/config.fish; do
		link "$config/$file" "$file"
	done
	commands=(dsh sshkeygen update)
	case $profile in
	workstation | noctalia)
		commands+=(browser terminal)
		link "$config/Code/User/keybindings.json" Code/User/keybindings.json
		for file in Code/User/settings.json ghostty/config.ghostty; do
			[[ -s $config/$file ]] || missing "$config/$file is missing or empty"
		done
		if [[ $profile == noctalia ]]; then
			commands+=(files)
			link "$config/umbriel/config.toml" umbriel/config.toml
			link "$config/noctalia/config.toml" noctalia/config.toml
		fi
		;;
	server | omarchy) ;;
	*) missing "Unknown profile $profile" ;;
	esac
	for tool in "${commands[@]}"; do
		link "$HOME/.local/bin/$tool" "bin/$tool"
		[[ -x $HOME/.local/bin/$tool ]] || missing "$tool is not executable"
	done
	if ((failures)); then
		echo "$failures checks failed" >&2
		exit 1
	fi
	echo "Installed links and prerequisites passed"
}

main "$@"
