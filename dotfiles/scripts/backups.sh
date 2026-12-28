#!/usr/bin/env bash
# Sourced by setup.sh. Backup queues belong to the current setup run.
originals=() destinations=() moved=0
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

# Only list backup directories. Never descend into their contents.
list_backups() {
	local config=${XDG_CONFIG_HOME:-$HOME/.config} state=${MISE_STATE_DIR:-${XDG_STATE_HOME:-$HOME/.local/state}/mise}
	local path found=false
	for path in "$HOME"/.shell-config.backup.?????? "$config"/mise.backup.?????? \
		"$config"/*/.dotfiles-backup.?????? "$state"/dotfiles-backups/*; do
		[[ -d $path && ! -L $path ]] || continue
		printf '%s\n' "$path"
		found=true
	done
	if [[ $found == false ]]; then echo "No backup directories found."; fi
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
	list_backups
fi
