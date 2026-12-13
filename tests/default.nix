{
  inputs,
  hosts,
  mkHost,
}:
let
  inherit (inputs) nixpkgs;
in
{
  disk = import ./disk.nix { inherit inputs; };

  # Use placeholder hardware only for hosts awaiting installation.
  security = import ./security.nix {
    inherit nixpkgs;
    configurations = nixpkgs.lib.genAttrs hosts (
      name:
      inputs.self.nixosConfigurations.${name} or (mkHost name {
        nixpkgs.hostPlatform = "x86_64-linux";
        disko.devices.disk.main.device = "/dev/test";
      })
    );
  };
}
