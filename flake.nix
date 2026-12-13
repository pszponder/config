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
      mkHost =
        name:
        nixpkgs.lib.nixosSystem {
          # Modules can request inputs to access Disko and llm-agents.
          specialArgs = { inherit inputs; };
          modules = [
            ./hosts/${name}
            { networking.hostName = name; }
          ];
        };
      # The installer lists templates. Only complete hosts can be rebuilt.
      ready =
        name:
        builtins.all (file: builtins.pathExists (./hosts + "/${name}/${file}")) [
          "default.nix"
          "hardware-configuration.nix"
          "disk.nix"
        ];
    in
    {
      checks.x86_64-linux.disk = import ./tests/disk.nix { inherit inputs; };
      checks.x86_64-linux.podman = import ./tests/podman.nix {
        pkgs = nixpkgs.legacyPackages.x86_64-linux;
      };
      nixosConfigurations = nixpkgs.lib.genAttrs (builtins.filter ready (builtins.attrNames (builtins.readDir ./hosts))) mkHost;
    };
}
