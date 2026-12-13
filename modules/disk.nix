{ inputs, config, ... }:
{
  imports = [ inputs.disko.nixosModules.disko ];
  # Swap lives in compressed RAM. There is no disk swap for hibernation.
  zramSwap.enable = true;

  # The generated hosts/<name>/disk.nix supplies the device path.
  disko.devices.disk.main = {
    type = "disk";
    content = {
      type = "gpt";
      partitions = {
        # Firmware reads the unencrypted EFI partition before root is unlocked.
        EFI = {
          priority = 1;
          type = "EF00";
          size = "1G";
          content = {
            type = "filesystem";
            format = "vfat";
            mountpoint = "/boot";
            mountOptions = [ "umask=0077" ];
          };
        };
        # Use the remaining space for one encrypted root, including /home and /nix.
        system = {
          size = "100%";
          type = "8309";
          content = {
            type = "luks";
            # Disko prompts at installation. The initrd asks again at boot.
            name = "${config.networking.hostName}-crypt";
            extraFormatArgs = [
              "--type"
              "luks2"
            ];
            content = {
              type = "filesystem";
              format = "ext4";
              mountpoint = "/";
            };
          };
        };
      };
    };
  };
}
