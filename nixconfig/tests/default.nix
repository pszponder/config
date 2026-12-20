{
  inputs,
  hosts,
  mkHost,
}:
let
  inherit (inputs) nixpkgs;
  hardware = {
    nixpkgs.hostPlatform = "x86_64-linux";
    disko.devices.disk.main.device = "/dev/test";
  };
  # Keep this fixture out of the installer and nixosConfigurations.
  server =
    storage:
    nixpkgs.lib.nixosSystem {
      specialArgs = { inherit inputs; };
      modules = [
        hardware
        ../profiles/server.nix
        {
          system.stateVersion = "26.11";
          machine.storage = storage;
          boot.initrd.network.ssh.authorizedKeys = nixpkgs.lib.optional (
            storage == "ssh"
          ) "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIK3u/yj6lG4uCVnspwfs97EPcYsUuSvHwNIHs3Lr4emy fixture";
          # Test-only public key. No private key is retained.
          users.users.piotr.openssh.authorizedKeys.keys = [
            "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIK3u/yj6lG4uCVnspwfs97EPcYsUuSvHwNIHs3Lr4emy fixture"
          ];
        }
      ];
    };
in
{
  disk = import ./disk.nix { inherit inputs; };

  security = import ./security.nix {
    inherit nixpkgs;
    configurations =
      nixpkgs.lib.genAttrs hosts (name: inputs.self.nixosConfigurations.${name} or (mkHost name hardware))
      // {
        "server fixture" = server "console";
        "ssh unlock fixture" = server "ssh";
        "plain fixture" = server "plain";
      };
  };
}
