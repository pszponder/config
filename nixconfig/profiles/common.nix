{ config, lib, ... }:
{
  imports = [
    ../modules/disk.nix
    ../modules/remote-access.nix
    ../modules/maintenance.nix
    ../users/piotr.nix
  ];

  options.machine.role = lib.mkOption {
    type = lib.types.enum [
      "workstation"
      "server"
    ];
    readOnly = true;
    description = "Role selected by the host profile, independent of physical or virtual hardware.";
  };

  config = {
    assertions = [
      {
        assertion = config.machine.role == "server" || config.machine.storage == "console";
        message = "Workstations require console-unlocked LUKS for desktop login.";
      }
    ];
    i18n.defaultLocale = lib.mkDefault "en_US.UTF-8";
    nix.settings.experimental-features = [
      "nix-command"
      "flakes"
    ];
    boot.loader = {
      systemd-boot = {
        enable = true;
        configurationLimit = 5;
      };
      efi.canTouchEfiVariables = true;
    };
  };
}
