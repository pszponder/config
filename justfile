default:
    @just --list

# Preview changes to managed files
dots-diff:
    cd dotfiles && mise dot diff

# Apply the user configuration
dots:
    cd dotfiles && mise dot apply

# Build and activate a NixOS configuration
rebuild host=`hostname`:
    cd nixconfig && just switch {{ quote(host) }}

# Build a configuration for the next boot
[confirm("Install this configuration for the next boot?")]
boot host=`hostname`:
    sudo nixos-rebuild boot --flake ./nixconfig#{{ quote(host) }}

# Refresh all flake inputs
update:
    cd nixconfig && just update

# Validate NixOS and check the shared development shell
check:
    nixfmt --check devenv.nix
    cd nixconfig && just validate
