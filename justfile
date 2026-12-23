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

# Check the portable scripts and config files without applying user settings
check-dots:
    #!/usr/bin/env bash
    set -euo pipefail
    # Check portable files from the repository root, including untracked additions.
    main() {
        local -a files=(
            setup.sh scripts/*.sh
            dotfiles/*.sh dotfiles/scripts/bootstrap-*.sh dotfiles/tests/*.sh
            dotfiles/dots/{bash/bashrc,bin/*,lib/*.sh,omarchy/hooks/*/*,theme/bin/*,theme/lib/*.sh}
            dotfiles/dots/{shell/*.sh,shell/aliases*,claude/*.sh,noctalia/*.sh}
        )
        shfmt -ln bash -d "${files[@]}"
        shellcheck -s bash -S warning "${files[@]}"
        zsh -n dotfiles/dots/zsh/zshrc
        git ls-files --cached --others --exclude-standard -z -- '*.fish' | xargs -0 -r fish_indent --check
        git ls-files --cached --others --exclude-standard -z -- '*.md' '*.json' '*.toml' '*.yaml' '*.yml' ':!nixconfig/**' ':!**/lazy-lock.json' | xargs -0 -r oxfmt --check --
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

# Require every automated suite, including container coverage
test-all: check test-profiles test-shells test-theme test-scripts test-containers

# Inspect installed links and dependencies without applying changes
smoke:
    bash dotfiles/tests/smoke.sh
