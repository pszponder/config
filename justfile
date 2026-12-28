# Manage user configuration with mise
mod dots "dotfiles/justfile"

# Build and maintain NixOS hosts
mod nix "nixconfig/justfile"

default:
    @just --list --list-submodules

# Switch this checkout’s GitHub origin to SSH
remote-ssh:
    @bash scripts/remote-ssh.sh

# Install standalone Betterleaks hooks for this checkout
setup-git-hooks:
    @bash scripts/setup-git-hooks.sh

# Validate portable files, the development shell and NixOS
check: check-dots
    nixfmt --check devenv.nix
    cd nixconfig && just validate

# Format the whole repository
fmt:
    just portable-format write
    nixfmt devenv.nix
    cd nixconfig && just fmt

# Check portable files and local Markdown links
check-dots: (portable-format "check")
    perl scripts/check-links.pl

[private]
portable-format mode:
    #!/usr/bin/env bash
    set -euo pipefail
    # Check portable files from the repository root, including untracked additions.
    main() {
        local -a files=(
            setup.sh scripts/*.sh
            dotfiles/scripts/*.sh dotfiles/tests/*.sh
            dotfiles/dots/{bash/bashrc,bin/*,lib/*.sh,omarchy/hooks/*/*,theme/bin/*,theme/lib/*.sh}
            dotfiles/dots/{shell/*.sh,shell/aliases*,claude/*.sh}
        )
        local shell=-d fish=--check ox=--check
        if [[ {{mode}} == write ]]; then
            shell=-w fish=--write ox=--write
        fi
        shfmt -ln bash "$shell" "${files[@]}"
        shellcheck -s bash -S warning "${files[@]}"
        zsh -n dotfiles/dots/zsh/zshrc
        git ls-files --cached --others --exclude-standard -z -- '*.fish' | xargs -0 -r fish_indent "$fish"
        git ls-files --cached --others --exclude-standard -z -- '*.md' '*.json' '*.toml' '*.yaml' '*.yml' ':!nixconfig/**' ':!**/lazy-lock.json' | xargs -0 -r oxfmt "$ox" --
    }

    main "$@"

# Exercise profile transitions with temporary homes and the installed mise
test-profiles:
    bash dotfiles/tests/profiles.sh

# Start interactive shells with isolated homes and optional tools hidden
test-shells:
    bash dotfiles/tests/shells.sh

# Switch themes in a temporary home with app reloads recorded, not sent
test-theme:
    bash dotfiles/tests/theme.sh

# Exercise user commands without updating the machine or generating keys
test-scripts:
    bash dotfiles/tests/scripts.sh

# Repeat the profile suite inside a disposable offline Ubuntu container
test-containers:
    bash dotfiles/tests/containers.sh

# Run checks and isolated tests without a container runtime
test: check test-profiles test-shells test-theme test-scripts

# Include the offline Ubuntu profile suite
test-ci: test test-containers

# Keep existing callers working
[private]
test-all: test-ci

# Check the installed profile, dependencies, mise trust and Git hooks
doctor:
    bash dotfiles/tests/smoke.sh

# Show host, checkout, profile and tool versions
info:
    @bash scripts/info.sh
