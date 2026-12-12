#!/usr/bin/env bash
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

# @description Find or install mise, then apply this checkout's dotfiles.
# @arg $@ string Arguments forwarded to mise dot apply.
main() {
    local repo_dir mise_bin
    repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

    if ! mise_bin=$(command -v mise); then
        mise_bin=${MISE_INSTALL_PATH:-"$HOME/.local/bin/mise"}
        if [[ ! -x $mise_bin ]]; then
            confirm_install
            install_mise "$mise_bin"
            if [[ ! -x $mise_bin ]]; then
                printf 'The mise installer did not create an executable at %s.\n' "$mise_bin" >&2
                return 1
            fi
            "$mise_bin" -C "$repo_dir" trust
        fi
    fi

    exec "$mise_bin" -C "$repo_dir" dot apply "$@"
}

main "$@"
