#!/usr/bin/env bash
# Set up mise and apply this checkout's dotfiles and machine configuration.

set -euo pipefail

# @description Download and run the official mise installer, then remove the temporary file.
# @arg $1 string Executable path to install to.
install_mise() (
	local mise_path=$1 installer
	installer=$(mktemp)
	trap 'rm -f -- "$installer"' EXIT
	curl -fsSL --proto '=https' https://mise.run -o "$installer"
	MISE_INSTALL_PATH="$mise_path" sh "$installer"
)

# @description Ask for consent to install mise and trust this checkout.
confirm_install() {
	local answer
	printf 'mise was not found. Install it from https://mise.run and trust this checkout? [y/N] ' >&2
	if ! read -r answer || [[ $answer != [Yy] && $answer != [Yy][Ee][Ss] ]]; then
		printf 'Bootstrap requires mise.\n' >&2
		return 1
	fi
}

# @description Back up existing config paths that would block mise from linking this checkout.
# @arg $1 string Directory containing the repo's mise config.
backup_mise_config() {
	local source_dir=$1 config_dir file path
	local -a conflicts=()
	config_dir=${XDG_CONFIG_HOME:-"$HOME/.config"}/mise

	if [[ -L $config_dir ]]; then
		conflicts+=("$config_dir")
	else
		for file in config.toml config.linux.toml config.nixos.toml config.workstation.toml config.noctalia.toml miserc.toml; do
			path="$config_dir/$file"
			if [[ -e $path || -L $path ]] && ! [[ -L $path && $path -ef "$source_dir/$file" ]]; then
				conflicts+=("$path")
			fi
		done
	fi

	backup_conflicts "mise config" "${config_dir}.backup.XXXXXX" "${conflicts[@]}"
}

backup_shell_config() {
	local source_dir=$1 shell path
	local -a conflicts=()

	for shell in bash zsh; do
		path="$HOME/.${shell}rc"
		if [[ -e $path || -L $path ]] && ! [[ -L $path && $path -ef "$source_dir/$shell/${shell}rc" ]]; then
			conflicts+=("$path")
		fi
	done

	backup_conflicts "shell config" "$HOME/.shell-config.backup.XXXXXX" "${conflicts[@]}"
}

# @description Move conflicting paths to a new backup directory with consent.
backup_conflicts() {
	local description=$1 backup_template=$2 backup_dir answer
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

	backup_dir=$(mktemp -d "$backup_template")
	printf 'Backing up %s to %s\n' "$description" "$backup_dir" >&2
	mv -- "$@" "$backup_dir/"
}

# @description Find or install mise, then bootstrap from the current checkout.
# @arg $@ string Arguments forwarded to mise bootstrap.
main() {
	local repo_dir mise_bin mise_dir arg preview=false
	repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

	local role="" desktop="" profile="" profile_dir
	local -a args=()
	profile_dir=${XDG_CONFIG_HOME:-"$HOME/.config"}/dotfiles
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
			none | noctalia) desktop=$2 ;;
			*)
				echo "Expected --desktop none|noctalia" >&2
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
				echo "Dotfile options: --role server|workstation [--desktop none|noctalia]"
			fi
			args+=("$arg")
			;;
		esac
		shift
	done
	set -- "${args[@]}"
	if [[ -n $desktop && $role != workstation ]]; then
		echo "--desktop requires --role workstation" >&2
		return 2
	fi
	if [[ -n $role ]]; then
		profile=$role
		if [[ $desktop == noctalia ]]; then
			profile=noctalia
		fi
		export DOTFILES_PROFILE=$profile
		printf 'Dotfile profile: %s\n' "$profile"
	fi
	if [[ $preview == false ]]; then
		if [[ -n $profile ]]; then
			for arg in server workstation noctalia; do
				if [[ -L $profile_dir/$arg || (-e $profile_dir/$arg && (! -f $profile_dir/$arg || -s $profile_dir/$arg)) ]]; then
					printf 'Expected an empty profile marker at %s\n' "$profile_dir/$arg" >&2
					return 1
				fi
			done
		fi
		backup_mise_config "$repo_dir/dots/mise"
	fi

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

	# Bootstrap hooks and tasks also invoke mise by name.
	if ! command -v mise >/dev/null; then
		mise_dir=$(cd -- "$(dirname -- "$mise_bin")" && pwd)
		export PATH="$mise_dir:$PATH"
	fi

	if [[ $preview == true ]]; then
		MISE_CONFIG_DIR="$repo_dir/dots/mise" exec "$mise_bin" -C "$repo_dir" bootstrap "$@"
	fi

	backup_shell_config "$repo_dir/dots"
	MISE_CONFIG_DIR="$repo_dir/dots/mise" "$mise_bin" -C "$repo_dir" dot apply
	if [[ -n $profile ]]; then
		mkdir -p "$profile_dir"
		touch "$profile_dir/$profile"
		for arg in server workstation noctalia; do
			if [[ $arg != "$profile" ]]; then
				rm -f -- "$profile_dir/$arg"
			fi
		done
	fi
	exec "$mise_bin" -C "$repo_dir" bootstrap "$@"
}

main "$@"
