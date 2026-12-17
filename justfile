set shell := ["bash", "-eu", "-o", "pipefail", "-c"]
set positional-arguments

# Git pathspecs shared by formatting and checking (includes untracked files).
nix_files := "'*.nix' ':(exclude)hosts/*/hardware-configuration.nix'"
oxfmt_files := "'*.md' '*.json' '*.yaml' '*.yml' '*.toml'"
bash_files := "'*.sh' '*.bash'"

# Match scheduled Nix garbage collection by default.
gc_age := "30d"

# List available recipes
default:
    @just --list

# Switch this checkout's GitHub origin to SSH
remote-ssh:
    @bash scripts/remote-ssh.sh

# Generate both files on the target machine without modifying the disk
bootstrap-hardware host disk:
    bash scripts/bootstrap-hardware.sh "$1" "$2"

# Exercise encrypted boot on a disposable UEFI VM (requires KVM)
test-disk:
    nix build -L --no-link .#checks.x86_64-linux.disk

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
    nix flake check --no-build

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

# Refresh flake inputs, then confirm and activate the system
upgrade host=`hostname`: update (switch host)

# Show system profile generations
history:
    nix profile history --profile /nix/var/nix/profiles/system

# Explore this checkout's flake outputs interactively
repl:
    nix repl .

# List automatic garbage collection roots
gc-roots:
    ls -l /nix/var/nix/gcroots/auto/

# Preview cleanup without deleting generations or store paths (e.g. just gc-preview 7d)
[arg("age", pattern="[1-9][0-9]*d")]
gc-preview age=gc_age:
    sudo nix-collect-garbage --dry-run --delete-older-than "$1"

# Prune old profile generations and collect garbage (e.g. just gc 7d)
[arg("age", pattern="[1-9][0-9]*d")]
[confirm("Prune profile generations older than " + age + " and collect garbage? [y/N]")]
gc age=gc_age:
    sudo nix-collect-garbage --delete-older-than "$1"
