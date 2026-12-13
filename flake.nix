{
  description = "NixOS workstations";
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    llm-agents.url = "github:numtide/llm-agents.nix";
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{ nixpkgs, ... }:
    let
      mkHost =
        name:
        nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs; };
          modules = [
            ./hosts/${name}
            { networking.hostName = name; }
          ];
        };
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
      nixosConfigurations = nixpkgs.lib.genAttrs (builtins.filter ready (builtins.attrNames (builtins.readDir ./hosts))) mkHost;
    };
}
