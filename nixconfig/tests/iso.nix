{ inputs }:
let
  inherit (inputs) nixpkgs;
  pkgs = nixpkgs.legacyPackages.x86_64-linux;
  iso = nixpkgs.lib.nixosSystem {
    modules = [
      (nixpkgs + "/nixos/modules/installer/cd-dvd/installation-cd-minimal.nix")
      ({ lib, ... }: {
        nixpkgs.hostPlatform = "x86_64-linux";
        boot = {
          loader.timeout = lib.mkForce 1;
          kernelParams = [ "console=ttyS0" ];
          kernelModules = [
            "qemu_fw_cfg"
            "9p"
            "9pnet_virtio"
          ];
        };
        isoImage.squashfsCompression = "zstd -Xcompression-level 1";
        # Keep source inputs available even on isolated guest networks.
        isoImage.storeContents =
          map (name: inputs.${name}.outPath) [
            "nixpkgs"
            "disko"
            "umbriel"
            "noctalia"
            "noctalia-greeter"
            "luciole"
          ]
          ++ [ inputs.umbriel.inputs.xdg-desktop-portal-umbriel.outPath ];
        services.openssh = {
          enable = true;
          settings = {
            PasswordAuthentication = lib.mkForce false;
            KbdInteractiveAuthentication = lib.mkForce false;
          };
        };
        systemd.services.sshd.preStart = ''
          install -Dm600 /sys/firmware/qemu_fw_cfg/by_name/opt/test-key/raw /root/.ssh/authorized_keys
        '';
      })
    ];
  };
in
pkgs.linkFarm "installation-test" {
  image = iso.config.system.build.isoImage;
  firmware = pkgs.OVMF.fd;
}
