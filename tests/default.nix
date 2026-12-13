{
  inputs,
  hosts,
  mkHost,
}:
let
  # Short for nixpkgs = inputs.nixpkgs.
  inherit (inputs) nixpkgs;
in
{
  # These names become the disk and security checks in flake.nix.
  disk = import ./disk.nix { inherit inputs; };

  # Use placeholder hardware only for hosts awaiting installation.
  security = import ./security.nix {
    inherit nixpkgs;
    configurations = nixpkgs.lib.genAttrs hosts (
      name:
      # self points back to this flake’s outputs. The or expression only
      # builds a fallback configuration if the host entry is missing.
      inputs.self.nixosConfigurations.${name} or (mkHost name {
        nixpkgs.hostPlatform = "x86_64-linux";
        disko.devices.disk.main.device = "/dev/test";
      })
    );
  };
}
