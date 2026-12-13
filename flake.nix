{
  description = "NixOS workstations";
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    llm-agents.url = "github:numtide/llm-agents.nix";
    disko = {
      url = "github:nix-community/disko";
      # Use the same nixpkgs revision for Disko and the host.
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{ nixpkgs, ... }:
    let
      hosts = builtins.filter (name: builtins.pathExists (./hosts + "/${name}/default.nix")) (
        builtins.attrNames (builtins.readDir ./hosts)
      );
      mkHost =
        name: hardware:
        nixpkgs.lib.nixosSystem {
          # Modules can request inputs to access Disko and llm-agents.
          specialArgs = { inherit inputs; };
          modules = [
            hardware
            ./hosts/${name}
            { networking.hostName = name; }
          ];
        };
      # The installer lists templates. Only complete hosts can be rebuilt.
      ready =
        name:
        builtins.all (file: builtins.pathExists (./hosts + "/${name}/${file}")) [
          "hardware-configuration.nix"
          "disk.nix"
        ];
    in
    {
      checks.x86_64-linux = {
        disk = import ./tests/disk.nix { inherit inputs; };
        podman = import ./tests/podman.nix {
          pkgs = nixpkgs.legacyPackages.x86_64-linux;
        };
        # Evaluate the real host modules even before the first installation.
        security = import ./tests/security.nix {
          inherit nixpkgs;
          configurations = nixpkgs.lib.genAttrs hosts (
            name:
            if ready name then
              inputs.self.nixosConfigurations.${name}
            else
              mkHost name {
                nixpkgs.hostPlatform = "x86_64-linux";
                disko.devices.disk.main.device = "/dev/test";
              }
          );
        };
      };
      nixosConfigurations = nixpkgs.lib.genAttrs (builtins.filter ready hosts) (
        name:
        mkHost name {
          imports = [
            ./hosts/${name}/hardware-configuration.nix
            ./hosts/${name}/disk.nix
          ];
        }
      );
    };
}
