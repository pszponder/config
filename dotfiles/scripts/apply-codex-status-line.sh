#!/usr/bin/env bash
set -euo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
codex_home=${CODEX_HOME:-$HOME/.codex}
# Resolve a relative CODEX_HOME before running mise in the isolated directory.
case "$codex_home" in
	/*) ;;
	*) codex_home="$PWD/$codex_home" ;;
esac

config_dir=$(mktemp -d)
trap 'rm -rf -- "$config_dir"' EXIT
cp "$script_dir/../dots/codex/status-line.toml" "$config_dir/status-line.toml"
cat > "$config_dir/config.toml" <<'TOML'
[dotfiles."~/config.toml/status-line"]
source = "status-line.toml"
merge = true
permissions = "0600"
TOML

# Edit entries require a literal target path. Scope ~ to CODEX_HOME and load
# only the merge rule so this nested apply cannot run the bootstrap hook again.
HOME="$codex_home" MISE_CONFIG_DIR="$config_dir" MISE_STATE_DIR="$config_dir/state" \
	MISE_TRUSTED_CONFIG_PATHS="$config_dir" mise -C "$config_dir" dot apply --yes
