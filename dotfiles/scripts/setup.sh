#!/usr/bin/env bash
# Set up mise and apply this checkout's dotfiles and machine configuration.
# Run as the target user. Installing a missing mise requires curl and consent.

set -euo pipefail

# Download the installer into a temporary file and isolate its cleanup trap.
install_mise() (
	local mise_path=$1 installer
	installer=$(mktemp)
	trap 'rm -f -- "$installer"' EXIT
	curl -fsSL --proto '=https' https://mise.run -o "$installer"
	MISE_INSTALL_PATH="$mise_path" sh "$installer"
)

# Require explicit consent before downloading mise and trusting the checkout.
confirm_install() {
	local answer
	printf 'mise was not found. Install it from https://mise.run and trust this checkout? [y/N] ' >&2
	if ! read -r answer || [[ $answer != [Yy] && $answer != [Yy][Ee][Ss] ]]; then
		printf 'Bootstrap requires mise.\n' >&2
		return 1
	fi
}

# Omarchy's font and text-size commands edit this file in place.
seed_omarchy_ghostty_config() {
	local target=$1/ghostty/config

	[[ ! -e $target && ! -L $target ]] || return 0
	mkdir -p -- "${target%/*}"
	(
		set -o noclobber
		printf 'font-family = "CaskaydiaCove Nerd Font"\nfont-size = 12\n' >"$target"
	)
}

# mise prunes directory groups. Check separately for retired single-file links
# and leave locally replaced files and links alone.
prune_profile_links() {
	local source=$1 profile=$2 preview=$3 config target relative
	local -a links=()
	config=${XDG_CONFIG_HOME:-"$HOME/.config"}

	# Fixed Catppuccin files and wallpaper links that the theme command replaced
	# (docs/theming.md).
	links+=(
		"$config/atuin/themes/catppuccin-mocha-teal.toml" atuin/themes/catppuccin-mocha-teal.toml
		"$config/btop/themes/catppuccin_mocha.theme" btop/themes/catppuccin_mocha.theme
		"$config/delta/themes/catppuccin.gitconfig" delta/themes/catppuccin.gitconfig
		"$config/noctalia/sync-wallpaper.sh" noctalia/sync-wallpaper.sh
		"$HOME/Pictures/wallpapers/catppuccin-latte.png" wallpapers/catppuccin-latte.png
		"$HOME/Pictures/wallpapers/catppuccin-mocha.png" wallpapers/catppuccin-mocha.png
	)
	if [[ $profile != noctalia ]]; then
		links+=(
			"$HOME/.local/bin/files" bin/files
		)
	fi
	if [[ $profile == server ]]; then
		links+=(
			"$config/Code/User/keybindings.json" Code/User/keybindings.json
		)
	fi
	if [[ $profile != omarchy ]]; then
		for target in "$source"/omarchy/themed/*.tpl; do
			relative="omarchy/themed/${target##*/}"
			links+=("$config/$relative" "$relative")
		done
		links+=(
			"$config/hypr/autostart.lua" hypr/autostart.lua
			"$config/hypr/bindings.lua" hypr/bindings.lua
			"$config/hypr/hyprsunset.conf" hypr/hyprsunset.conf
			"$config/hypr/idle-suspend.qml" hypr/idle-suspend.qml
			"$config/hypr/looknfeel.lua" hypr/looknfeel.lua
			"$config/omarchy/hooks/theme-set.d/50-dotfiles" omarchy/hooks/theme-set.d/50-dotfiles
			"$config/omarchy/hooks/post-update.d/50-dotfiles" omarchy/hooks/post-update.d/50-dotfiles
		)
	fi
	# Omarchy keeps its own default-app lists and launchers.
	if [[ $profile != workstation && $profile != noctalia ]]; then
		links+=(
			"$config/mimeapps.list" mimeapps.list
			"$config/mimeapps.list" xdg/mimeapps.list
			"$config/xdg-terminals.list" xdg-terminals.list
			"$config/xdg-terminals.list" xdg/xdg-terminals.list
			"$HOME/.local/bin/browser" bin/browser
			"$HOME/.local/bin/terminal" bin/terminal
		)
	fi

	while ((${#links[@]})); do
		target=${links[0]} relative=${links[1]}
		links=("${links[@]:2}")
		if [[ -L $target && $(readlink -- "$target") == "$source/$relative" ]]; then
			if [[ $preview == true ]]; then
				printf 'Remove inactive dotfile link %s\n' "$target"
			else
				rm -- "$target"
			fi
		fi
	done
}

# Separate profile flags from args passed to mise and recognize preview-only requests.
parse_options() {
	local arg role="" desktop=""
	while (($#)); do
		arg=$1
		case "$arg" in
		--role)
			case ${2:-} in
			server | workstation) role=$2 ;;
			*)
				echo "Expected --role server|workstation" >&2
				return 2
				;;
			esac
			shift
			;;
		--desktop)
			case ${2:-} in
			none | noctalia | omarchy) desktop=$2 ;;
			*)
				echo "Expected --desktop none|noctalia|omarchy" >&2
				return 2
				;;
			esac
			shift
			;;
		*)
			if [[ $arg == --dry-run || $arg == --help || $arg =~ ^-[nyqvh]*[nh][nyqvh]*$ ]]; then
				preview=true
			fi
			if [[ $arg == --help || $arg == -h ]]; then
				echo "Usage: bash setup.sh dots [--role server|workstation [--desktop none|noctalia|omarchy]] [--dry-run] [mise bootstrap options]"
				exit 0
			fi
			args+=("$arg")
			;;
		esac
		shift
	done
	if [[ -n $desktop && $role != workstation ]]; then
		echo "--desktop requires --role workstation" >&2
		return 2
	fi
	if [[ -n $role ]]; then
		profile=$role
		if [[ -n $desktop && $desktop != none ]]; then
			profile=$desktop
		fi
		export DOTFILES_PROFILE=$profile
		printf 'Dotfile profile: %s\n' "$profile"
	fi
}

# Refuse to replace links or nonempty markers when changing profiles.
validate_markers() {
	local arg
	if [[ $preview == false && -n $profile ]]; then
		for arg in "${profiles[@]}"; do
			if [[ -L $profile_dir/$arg || (-e $profile_dir/$arg && (! -f $profile_dir/$arg || -s $profile_dir/$arg)) ]]; then
				printf 'Expected an empty profile marker at %s\n' "$profile_dir/$arg" >&2
				return 1
			fi
		done
	fi
}

# Check trust without triggering mise's interactive automatic trust.
check_trust() {
	local answer
	if mise_trusted "$mise_bin" "$repo_dir"; then
		return
	fi
	echo "Review $repo_dir/mise.toml before trusting this checkout." >&2
	if [[ $preview == true ]]; then
		echo "From the repository root, run mise -C dotfiles trust before previewing." >&2
		return 1
	fi
	printf 'Trust this mise configuration? [y/N] ' >&2
	read -r answer && [[ $answer == [Yy] || $answer == [Yy][Ee][Ss] ]] || return 1
	"$mise_bin" -C "$repo_dir" trust
}

# Find or install mise, then check pruning support before backing up user files.
prepare_mise() {
	local mise_dir
	if ! mise_bin=$(command -v mise); then
		mise_bin=${MISE_INSTALL_PATH:-"$HOME/.local/bin/mise"}
	fi
	if [[ ! -x $mise_bin ]]; then
		if [[ $preview == true ]]; then
			echo "Preview requires mise. Install mise and review dotfiles/mise.toml first." >&2
			return 1
		fi
		confirm_install
		install_mise "$mise_bin"
		if [[ ! -x $mise_bin ]]; then
			printf 'The mise installer did not create an executable at %s.\n' "$mise_bin" >&2
			return 1
		fi
		"$mise_bin" -C "$repo_dir" trust
	fi

	# Only explicit profile changes prune files. Reject incompatible mise
	# before moving any of the user's existing configuration.
	if [[ -n $profile ]] && ! "$mise_bin" bootstrap --help | grep -F -- '--prune-dotfiles' >/dev/null; then
		printf 'Unsupported mise at %s. Profile changes require mise bootstrap --prune-dotfiles. Update mise or check PATH.\n' "$mise_bin" >&2
		return 1
	fi
	check_trust

	# Bootstrap hooks and tasks also invoke mise by name.
	if ! command -v mise >/dev/null; then
		mise_dir=$(cd -- "$(dirname -- "$mise_bin")" && pwd)
		export PATH="$mise_dir:$PATH"
	fi
}

# Gather all conflict decisions before moving anything.
plan_backups() {
	if [[ $preview == false ]]; then
		backup_mise_config "$repo_dir/dots/mise"
	fi
	backup_cli_config "$repo_dir" "$mise_bin" "$preview" atuin/config.toml
	backup_cli_config "$repo_dir" "$mise_bin" "$preview" btop/btop.conf
	backup_cli_config "$repo_dir" "$mise_bin" "$preview" opencode/cli.json
	case $active_profile in
	workstation | noctalia) backup_ghostty_config "$preview" ;;
	esac
	backup_shell_config "$repo_dir/dots" "$preview"
}

# The project config links mise first so its global profile rules are available.
apply_profile() {
	trap restore_backups EXIT
	apply_backups
	DOTFILES_PROFILE=server MISE_CONFIG_DIR="$repo_dir/dots/mise" "$mise_bin" -C "$repo_dir" dot apply "${profile_dir%/*}/mise"
	"$mise_bin" -C "$repo_dir" bootstrap "$@"
	if [[ ! ${profile_dir%/*}/mise/config.toml -ef $repo_dir/dots/mise/config.toml ]]; then
		echo "The installed mise configuration does not point to this checkout." >&2
		return 1
	fi
	trap - EXIT
}

# Retire stale links and save the selection only after a successful deployment.
finish_profile() {
	local arg
	if [[ $active_profile == omarchy ]]; then
		seed_omarchy_ghostty_config "${profile_dir%/*}"
	fi
	if [[ -n $profile ]]; then
		prune_profile_links "$repo_dir/dots" "$profile" false
		mkdir -p "$profile_dir"
		touch "$profile_dir/$profile"
		for arg in "${profiles[@]}"; do
			if [[ $arg != "$profile" ]]; then
				rm -f -- "$profile_dir/$arg"
			fi
		done
	fi
}

# Resolve the requested profile and persist its marker only after a successful apply.
main() {
	local repo_dir mise_bin active_profile preview=false
	repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)

	local profile="" profile_dir
	local -a args=()
	profile_dir=${XDG_CONFIG_HOME:-"$HOME/.config"}/dotfiles

	parse_options "$@"
	if ((EUID == 0)); then
		echo "Run bootstrap as your regular user." >&2
		return 1
	fi
	# Let mise plan and back up conflicts for all managed files in both modes.
	set -- --force-dotfiles "${args[@]}"
	local -a profiles=()
	# shellcheck source=/dev/null
	source "$repo_dir/scripts/profile.sh"
	# shellcheck source=/dev/null
	source "$repo_dir/scripts/backups.sh"
	active_profile=$(resolve_profile "${profile_dir%/*}")
	if [[ $active_profile == omarchy ]]; then
		if [[ -z ${DOTFILES_PROFILE:-} && ! -e $profile_dir/omarchy ]]; then
			profile=omarchy
		fi
		export DOTFILES_PROFILE=omarchy
	fi
	validate_markers
	prepare_mise

	plan_backups
	if [[ -n $profile ]]; then
		set -- --prune-dotfiles "$@"
	fi
	if [[ $preview == true ]]; then
		if [[ -n $profile ]]; then
			prune_profile_links "$repo_dir/dots" "$profile" true
		fi
		MISE_CONFIG_DIR="$repo_dir/dots/mise" exec "$mise_bin" -C "$repo_dir" bootstrap "$@"
	fi

	apply_profile "$@"
	finish_profile
}

main "$@"
