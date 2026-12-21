# Build a generic live installer. The boot command appends a one-time SSH
# identity and authorized key to the initrd outside the Nix store.
{ inputs }:
let
  inherit (inputs) nixpkgs;
  live = nixpkgs.lib.nixosSystem {
    modules = [
      (nixpkgs + "/nixos/modules/installer/netboot/netboot-minimal.nix")
      ./netboot.nix
      ({ lib, ... }: {
        nixpkgs.hostPlatform = "x86_64-linux";
        system.stateVersion = "26.11";
        netboot.squashfsCompression = "zstd -Xcompression-level 1";
        boot.initrd.systemd.services.installer-identity = {
          wantedBy = [ "initrd.target" ];
          before = [ "initrd-switch-root.target" ];
          unitConfig.DefaultDependencies = false;
          serviceConfig.Type = "oneshot";
          script = ''
            # Stage the installer identity on writable runtime storage before SSH starts.
            main() {
              mkdir -p /run/installer
              cp /installer/* /run/installer/
            }

            main "$@"
          '';
        };
        services.openssh = {
          enable = true;
          hostKeys = lib.mkForce [
            {
              type = "ed25519";
              path = "/run/installer/host";
            }
          ];
          settings = {
            PasswordAuthentication = lib.mkForce false;
            KbdInteractiveAuthentication = lib.mkForce false;
          };
        };
        systemd.services.sshd.preStart = ''
          install -Dm600 /run/installer/admin.pub /root/.ssh/authorized_keys
        '';
      })
    ];
  };
in
live.config.system.build.kexecTree
