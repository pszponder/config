set shell := ["bash", "-eu", "-o", "pipefail", "-c"]
set positional-arguments

# Git pathspecs shared by formatting and checking (includes untracked files).
nix_files := "'*.nix' ':(exclude)hosts/*/hardware-configuration.nix'"
oxfmt_files := "'*.md' '*.json' '*.yaml' '*.yml' '*.toml'"
bash_files := "'*.sh' '*.bash'"

# Match scheduled Nix garbage collection: retain 30 days of generations.
gc_args := "--delete-older-than 30d"

# List available recipes
default:
    @just --list

# Generate hardware settings on the installed NixOS host
bootstrap-hardware host=`hostname`:
    #!/usr/bin/env bash
    set -euo pipefail
    target="hosts/$1/hardware-configuration.nix"
    [[ "$1" =~ ^[a-zA-Z0-9_-]+$ && -f "hosts/$1/default.nix" ]] || { echo "Create hosts/$1/default.nix first" >&2; exit 1; }
    [[ ! -e "$target" ]] || { echo "$target already exists" >&2; exit 1; }
    tmp=$(mktemp)
    trap 'rm -f "$tmp"' EXIT
    sudo nixos-generate-config --show-hardware-config > "$tmp"
    install -m 644 "$tmp" "$target"
    echo "Review $target and add it to Git."

# Format tracked and new files
fmt:
    git ls-files --cached --others --exclude-standard -z -- {{ nix_files }} | xargs -0 -r nixfmt
    git ls-files --cached --others --exclude-standard -z -- {{ oxfmt_files }} | xargs -0 -r oxfmt --write --
    git ls-files --cached --others --exclude-standard -z -- {{ bash_files }} | xargs -0 -r shfmt -ln bash -s -w

# Check formatting without changing files
fmt-check:
    git ls-files --cached --others --exclude-standard -z -- {{ nix_files }} | xargs -0 -r nixfmt --check
    git ls-files --cached --others --exclude-standard -z -- {{ oxfmt_files }} | xargs -0 -r oxfmt --check --
    git ls-files --cached --others --exclude-standard -z -- {{ bash_files }} | xargs -0 -r shfmt -ln bash -s -d

# Lint Nix and Bash files, excluding generated files and Zsh scripts
lint:
    statix check . --ignore 'hosts/*/hardware-configuration.nix'
    git ls-files --cached --others --exclude-standard -z -- {{ nix_files }} | xargs -0 -r deadnix --fail
    git ls-files --cached --others --exclude-standard -z -- {{ bash_files }} | xargs -0 -r shellcheck --shell=bash

# Validate flake outputs
check:
    nix flake check

# Run formatting, linting, and flake checks
validate: fmt-check lint check

# Fix formatting, then run all validation checks
ok: fmt validate

# Build a host without activating it; creates ./result
build host=`hostname`:
    nix build .#nixosConfigurations.{{ quote(host) }}.config.system.build.toplevel --out-link ./result

# Build and compare packages with the currently running local system
diff host=`hostname`: (build host)
    nix store diff-closures /run/current-system ./result

# Build and preview activation changes without applying them
preview host=`hostname`:
    sudo nixos-rebuild dry-activate --flake .#{{ quote(host) }}

# Activate temporarily, preserving the current boot default
[confirm("Build and temporarily activate the system configuration? [y/N]")]
test host=`hostname`:
    sudo nixos-rebuild test --flake .#{{ quote(host) }}

# Confirm, build, and activate as the boot default
[confirm("Build and activate the system configuration? [y/N]")]
switch host=`hostname`:
    sudo nixos-rebuild switch --flake .#{{ quote(host) }}

# Update flake.lock; optionally name specific inputs
update *inputs:
    nix flake update "$@"

# Show system profile generations
history:
    nix profile history --profile /nix/var/nix/profiles/system

# Explore this checkout's flake outputs interactively
repl:
    nix repl .

# List automatic garbage collection roots
gc-roots:
    ls -l /nix/var/nix/gcroots/auto/

# Preview cleanup without deleting generations or store paths
gc-preview:
    sudo nix-collect-garbage --dry-run {{ gc_args }}

# Confirm pruning generations older than 30 days and collecting garbage
[confirm("Prune generations older than 30 days and collect garbage? [y/N]")]
gc:
    sudo nix-collect-garbage {{ gc_args }}
