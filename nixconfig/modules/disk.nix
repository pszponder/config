{ inputs, config, ... }:
let
  encrypted = config.machine.storage != "plain";
  root = {
    type = "filesystem";
    format = "ext4";
    mountpoint = "/";
  };
in
{
  # Disko defines the disko.devices options and generates filesystem
  # and boot settings from the layout below.
  imports = [
    inputs.disko.nixosModules.disko
    ./remote-unlock.nix
  ];
  # Swap lives in compressed RAM. There is no disk swap for hibernation.
  zramSwap.enable = true;

  # The generated hosts/<name>/disk.nix supplies the device path.
  disko.devices.disk.main = {
    type = "disk";
    content = {
      # Read each content block from the outside in. The disk holds a GPT
      # partition table and each partition describes what goes inside it.
      type = "gpt";
      partitions = {
        # Firmware reads the unencrypted EFI partition before root is unlocked.
        EFI = {
          # Disko allocates this partition first. EF00 identifies it as EFI.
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
        # Use the remaining space for one root filesystem, including /home and /nix.
        system = {
          size = "100%";
          type = if encrypted then "8309" else "8300";
          content =
            if !encrypted then
              root
            else
              {
                # The ext4 filesystem below sits inside this encryption layer.
                type = "luks";
                # Disko prompts at installation. The initrd asks again at boot.
                # config reads the merged NixOS settings. For tpx1 the unlocked
                # device appears at /dev/mapper/tpx1-crypt.
                name = "${config.networking.hostName}-crypt";
                extraFormatArgs = [
                  "--type"
                  "luks2"
                ];
                content = root;
              };
        };
      };
    };
  };
}
