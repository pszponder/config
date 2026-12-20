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
  live = guest [
    (nixpkgs + "/nixos/modules/installer/netboot/netboot-minimal.nix")
    ../scripts/netboot.nix
    ({ lib, ... }: {
      boot.kernelModules = [ "qemu_fw_cfg" ];
      services.openssh = {
        enable = true;
        settings = {
          PasswordAuthentication = lib.mkForce false;
          KbdInteractiveAuthentication = lib.mkForce false;
        };
      };
      systemd.services.sshd.preStart = ''
        mkdir -p /root/.ssh
        cp /sys/firmware/qemu_fw_cfg/by_name/opt/test-key/raw /root/.ssh/authorized_keys
      '';
      netboot.squashfsCompression = "zstd -Xcompression-level 1";
    })
  ];
in
pkgs.linkFarm "remote-install-test" {
  installer = live.system.build.kexecTree;
  cmdline = pkgs.writeText "cmdline" "init=${live.system.build.toplevel}/init ${toString live.boot.kernelParams}";
  firmware = pkgs.OVMF.fd;
}
