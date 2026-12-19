# Disko's disposable VM supplies /tmp/secret.key during installation.
{ inputs }:
let
  # Use a minimal guest so the storage test needs no physical host files.
  vm = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = { inherit inputs; };
    modules = [
      ../modules/disk.nix
      {
        nixpkgs.hostPlatform = "x86_64-linux";
        system.stateVersion = "26.11";
        networking.hostName = "storage";
        boot.loader.systemd-boot.enable = true;
        disko.devices.disk.main = {
          # This is the guest’s virtual disk. The key file is only for this test.
          device = "/dev/vda";
          content.partitions.system.content.passwordFile = "/tmp/secret.key";
        };
        disko.tests = {
          # The Python test driver reads the boot prompt from the VM screen
          # before typing the test passphrase.
          enableOCR = true;
          bootCommands = ''
            machine.wait_for_text("[Pp]assphrase")
            machine.send_chars("secretsecret\n")
          '';
          # A marker in the second generation confirms the switch succeeded.
          extraConfig.specialisation.updated.configuration.environment.etc."generation".text = "updated";
          # After boot, check the live mounts and swap. The file in /root
          # must survive switching to the updated configuration.
          extraChecks = ''
            machine.wait_for_unit("multi-user.target")
            machine.succeed("cryptsetup status storage-crypt | grep -iw LUKS2")
            machine.succeed("test $(findmnt -no MAJ:MIN /) = $(lsblk -dnro MAJ:MIN /dev/mapper/storage-crypt)")
            machine.succeed("findmnt -M / -t ext4 && findmnt -M /boot -t vfat")
            machine.wait_until_succeeds("swapon --noheadings --show=NAME | grep -x /dev/zram0")
            machine.succeed("touch /root/persisted")
            # Give Nix a writable overlay on the VM's shared store.
            machine.succeed("mkdir -p /root/upper /root/work")
            machine.succeed("mount -t overlay overlay -o lowerdir=/nix/store,upperdir=/root/upper,workdir=/root/work /nix/store")
            machine.succeed("registration=$(grep -lFx \"$(readlink -f /run/current-system)\" /nix/store/*-closure-info/registration | head -n1) && nix-store --load-db < \"$registration\"")
            machine.succeed("nixos-rebuild switch --store-path $(readlink -f /run/current-system/specialisation/updated)")
            machine.succeed("grep -Fx updated /etc/generation && test -f /root/persisted")
          '';
        };
      }
    ];
  };
in
# Expose the install test as the build target for the disk check.
vm.config.system.build.installTest
