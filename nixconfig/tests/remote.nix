# Standalone VM fixtures. No workstation is a deployment target.
{ inputs }:
let
  inherit (inputs) nixpkgs;
  pkgs = nixpkgs.legacyPackages.x86_64-linux;
  guest =
    modules:
    (nixpkgs.lib.nixosSystem {
      specialArgs = { inherit inputs; };
      modules = modules ++ [
        {
          nixpkgs.hostPlatform = "x86_64-linux";
          system.stateVersion = "26.11";
          boot.kernelParams = [ "console=ttyS0" ];
        }
      ];
    }).config;
  live = import ./live.nix { inherit inputs; };
  target =
    version:
    guest [
      ../profiles/server.nix
      {
        networking.hostName = "remote-test";
        machine.storage = builtins.getEnv "VM_STORAGE";
        boot.initrd.network.ssh.authorizedKeys = [ (builtins.getEnv "VM_UNLOCK_KEY") ];
        nix.settings.extra-trusted-public-keys = [ (builtins.getEnv "VM_SIGNING_KEY") ];
        nixpkgs.flake.setFlakeRegistry = false;
        nixpkgs.flake.setNixPath = false;
        boot.initrd.availableKernelModules = [
          "virtio_pci"
          "virtio_blk"
          "virtio_net"
        ];
        disko.devices.disk.main = {
          device = "/dev/vda";
          content.partitions.system.content = nixpkgs.lib.optionalAttrs (
            builtins.getEnv "VM_STORAGE" != "plain"
          ) { passwordFile = "/tmp/disk.key"; };
        };
        users.users.piotr = {
          openssh.authorizedKeys.keys = [ (builtins.getEnv "VM_PUBLIC_KEY") ];
        };
        environment.etc."test-version".text = version;
      }
    ];
  first = (target "first").system.build;
in
pkgs.linkFarm "remote-install-test" {
  installer = "${live}/installer";
  cmdline = "${live}/cmdline";
  firmware = "${live}/firmware";
  anywhere = pkgs.nixos-anywhere;
  disko = first.diskoScript;
  system = first.toplevel;
  update = (target "second").system.build.toplevel;
}
