#!/usr/bin/env bash
# Seed the Codex status line while preserving existing user preferences.

set -euo pipefail

# @description Add the managed status line, validate the edited TOML, and check for concurrent changes before replacing the config.
# @arg $1 string Directory containing the bootstrap scripts.
# @arg $2 string Codex config directory used to stage the update.
# @arg $3 string Existing Codex config file to update.
update_preferences() (
	local script_dir=$1 codex_home=$2 config=$3
	local workdir temporary preferences status_line

	workdir=$(mktemp -d "$codex_home/.preferences-XXXXXX")
	trap 'rm -rf -- "$workdir"' EXIT
	temporary="$workdir/updated.toml"
	cp -p -- "$config" "$temporary"
	cp -- "$config" "$workdir/original.toml"
	preferences="$workdir/config.toml"
	CODEX_HOME="$workdir" MISE_CONFIG_DIR="$script_dir/../dots/mise" mise -C "$script_dir/.." dot apply "$preferences"

	# Extract the managed key with a TOML parser; do not copy arbitrary settings.
	status_line=$(taplo get --file-path "$preferences" --output-format toml tui.status_line)
	# Insert into a conventional [tui] table, preserving the original text.
	# If absent, append the table. Validation below rejects unsupported layouts
	# (such as an inline tui table) without changing the existing file.
	awk -v preference="status_line = $status_line" '
		{ print }
		/^[ \t]*\[[ \t]*(tui|"tui"|\047tui\047)[ \t]*\][ \t]*(#.*)?$/ {
			print preference
			inserted = 1
		}
		END {
			if (!inserted) {
				print "\n[tui]"
				print preference
			}
		}
	' "$workdir/original.toml" >"$temporary"

	taplo lint --no-auto-config --no-schema "$temporary"
	if ! cmp -s -- "$workdir/original.toml" "$config"; then
		echo "Codex config changed during setup. Rerun the task." >&2
		exit 1
	fi
	mv -- "$temporary" "$config"
	printf 'Added missing Codex preferences: %s\n' "$config"
)

# @description Seed a missing Codex config or add its missing status line while preserving existing preferences.
main() {
	local script_dir codex_home config

	script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
	codex_home=${CODEX_HOME:-${HOME:?HOME must be set}/.codex}
	config="$codex_home/config.toml"

	if [[ -L $codex_home || -L $config ]]; then
		printf 'Refusing to update symlink: %s\n' "$config" >&2
		return 1
	fi

	if [[ ! -e $config ]]; then
		MISE_CONFIG_DIR="$script_dir/../dots/mise" mise -C "$script_dir/.." dot apply "$config"
		return
	fi

	if ! command -v taplo >/dev/null; then
		echo "Updating an existing Codex config requires Taplo. Run this task inside devenv shell." >&2
		return 1
	fi
	taplo lint --no-auto-config --no-schema "$config"
	if taplo get --file-path "$config" --output-format json tui.status_line >/dev/null 2>&1; then
		printf 'Keeping existing Codex status bar: %s\n' "$config"
		return 0
	fi

	update_preferences "$script_dir" "$codex_home" "$config"
}

main "$@"
