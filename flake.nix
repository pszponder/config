{
  description = "NixOS workstations";
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    llm-agents.url = "github:numtide/llm-agents.nix";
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
      ready = name: builtins.pathExists (./hosts + "/${name}/hardware-configuration.nix");
    in
    {
      nixosConfigurations = nixpkgs.lib.genAttrs (builtins.filter ready [
        "kamigawa"
        "tpx1"
      ]) mkHost;
    };
}
