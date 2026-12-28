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

# Preserve unrelated mise files and links already pointing to this checkout.
backup_mise_config() {
	local source_dir=$1 config_dir file path
	local -a conflicts=()
	config_dir=${XDG_CONFIG_HOME:-"$HOME/.config"}/mise

	if [[ -L $config_dir ]]; then
		conflicts+=("$config_dir")
	else
		for file in config.toml config.linux.toml config.nixos.toml config.workstation.toml config.noctalia.toml config.omarchy.toml miserc.toml; do
			path="$config_dir/$file"
			if [[ -e $path || -L $path ]] && ! [[ -L $path && $path -ef "$source_dir/$file" ]]; then
				conflicts+=("$path")
			fi
		done
	fi

	backup_conflicts "mise config" "${config_dir}.backup.XXXXXX" "${conflicts[@]}"
}

# Collect conflicting startup files. On Omarchy the managed bashrc sources
# Omarchy's environment bootstrap itself. A preview lists them and lets the
# dry run show the links that replace them.
backup_shell_config() {
	local source_dir=$1 preview=$2 shell path
	local -a conflicts=()

	for shell in bash zsh; do
		path="$HOME/.${shell}rc"
		if [[ -e $path || -L $path ]] && ! [[ -L $path && $path -ef "$source_dir/$shell/${shell}rc" ]]; then
			conflicts+=("$path")
		fi
	done

	if [[ $preview == false ]]; then
		backup_conflicts "shell config" "$HOME/.shell-config.backup.XXXXXX" "${conflicts[@]}"
	elif ((${#conflicts[@]})); then
		printf 'Shell config requires backup before apply: %s\n' "${conflicts[@]}"
	fi
}

# Queue the supplied paths after the user approves this group.
backup_conflicts() {
	local description=$1 backup_template=$2 path answer
	shift 2
	if [[ $# -eq 0 ]]; then
		return 0
	fi

	printf 'Existing %s paths:\n' "$description" >&2
	printf '  %s\n' "$@" >&2
	printf 'Back up these paths and continue? [y/N] ' >&2
	if ! read -r answer || [[ $answer != [Yy] && $answer != [Yy][Ee][Ss] ]]; then
		printf 'Bootstrap stopped.\n' >&2
		return 1
	fi

	for path in "$@"; do
		originals+=("$path")
		destinations+=("$backup_template")
	done
}

# Wait for every approval before moving any files.
apply_backups() {
	local i path template="" directory
	for i in "${!originals[@]}"; do
		path=${originals[i]}
		if [[ $template != "${destinations[i]}" ]]; then
			template=${destinations[i]}
			directory=$(mktemp -d "$template")
		fi
		destinations[i]=$directory/${path##*/}
		printf 'Backing up %s to %s\n' "$path" "$directory" >&2
		mv -- "$path" "$directory/"
		moved=$((i + 1))
	done
}

restore_backups() {
	local i path
	for ((i = moved - 1; i >= 0; i--)); do
		path=${originals[i]}
		if [[ ! -e $path && ! -L $path ]]; then
			mv -- "${destinations[i]}" "$path" || true
		else
			echo "Review preserved backup: ${destinations[i]}" >&2
		fi
	done
}

# Back up an edited CLI config before the dotfiles' template or link replaces
# it. A matching render or the managed symlink can migrate directly.
backup_cli_config() {
	local repo=$1 mise=$2 preview=$3 file=$4
	local target=${XDG_CONFIG_HOME:-"$HOME/.config"}/$file

	[[ -e $target || -L $target ]] || return 0
	if [[ -L $target && $target -ef "$repo/dots/$file" ]]; then
		return 0
	fi
	if [[ ! -L $target ]] && (
		export MISE_CONFIG_DIR="$repo/dots/mise"
		"$mise" -C "$repo" dot status --missing "$target" >/dev/null ||
			env -u DOTFILES_PROFILE "$mise" -C "$repo" dot status --missing "$target" >/dev/null
	); then
		return 0
	fi
	if [[ $preview == true ]]; then
		printf 'CLI config requires backup before apply: %s\n' "$target"
	else
		backup_conflicts "$file" "${target%/*}/.dotfiles-backup.XXXXXX" "$target"
	fi
}

# Outside Omarchy, back up the legacy config before applying our defaults.
backup_ghostty_config() {
	local preview=$1 target=${XDG_CONFIG_HOME:-"$HOME/.config"}/ghostty/config

	[[ -e $target || -L $target ]] || return 0
	if [[ $preview == true ]]; then
		printf 'Ghostty config requires backup before apply: %s\n' "$target"
	else
		backup_conflicts "Ghostty config" "${target%/*}/.dotfiles-backup.XXXXXX" "$target"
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
				echo "Usage: ./bootstrap.sh [--role server|workstation [--desktop none|noctalia|omarchy]] [--dry-run] [mise bootstrap options]"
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

# Find or install mise, then check pruning support before backing up user files.
prepare_mise() {
	local mise_dir
	if ! mise_bin=$(command -v mise); then
		mise_bin=${MISE_INSTALL_PATH:-"$HOME/.local/bin/mise"}
	fi
	if [[ ! -x $mise_bin ]]; then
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
	if [[ $preview == false ]]; then
		backup_mise_config "$repo_dir/dots/mise"
	fi

	# Bootstrap hooks and tasks also invoke mise by name.
	if ! command -v mise >/dev/null; then
		mise_dir=$(cd -- "$(dirname -- "$mise_bin")" && pwd)
		export PATH="$mise_dir:$PATH"
	fi
}

# Resolve the requested profile and persist its marker only after a successful apply.
main() {
	local repo_dir mise_bin active_profile arg preview=false
	repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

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
	originals=() destinations=() moved=0
	active_profile=$(resolve_profile "${profile_dir%/*}")
	if [[ $active_profile == omarchy ]]; then
		if [[ -z ${DOTFILES_PROFILE:-} && ! -e $profile_dir/omarchy ]]; then
			profile=omarchy
		fi
		export DOTFILES_PROFILE=omarchy
	fi
	validate_markers
	prepare_mise

	backup_cli_config "$repo_dir" "$mise_bin" "$preview" atuin/config.toml
	backup_cli_config "$repo_dir" "$mise_bin" "$preview" btop/btop.conf
	backup_cli_config "$repo_dir" "$mise_bin" "$preview" opencode/cli.json
	case $active_profile in
	workstation | noctalia) backup_ghostty_config "$preview" ;;
	esac
	if [[ -n $profile ]]; then
		set -- --prune-dotfiles "$@"
	fi
	if [[ $preview == true ]]; then
		if [[ -n $profile ]]; then
			prune_profile_links "$repo_dir/dots" "$profile" true
		fi
		backup_shell_config "$repo_dir/dots" true
		MISE_CONFIG_DIR="$repo_dir/dots/mise" exec "$mise_bin" -C "$repo_dir" bootstrap "$@"
	fi

	backup_shell_config "$repo_dir/dots" false
	trap restore_backups EXIT
	apply_backups
	DOTFILES_PROFILE=server MISE_CONFIG_DIR="$repo_dir/dots/mise" "$mise_bin" -C "$repo_dir" dot apply "${profile_dir%/*}/mise"
	"$mise_bin" -C "$repo_dir" bootstrap "$@"
	trap - EXIT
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

main "$@"
