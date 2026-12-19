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

# Validate NixOS and check the shared development shell
check:
    nixfmt --check devenv.nix
    cd nixconfig && just validate
