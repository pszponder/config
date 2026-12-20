{ config, lib, ... }:
let
  access = config.users.users.piotr.openssh.authorizedKeys;
in
{
  options.machine.remoteAccess = lib.mkOption {
    type = lib.types.bool;
    default = false;
    description = "Enable key-only administration as piotr after boot.";
  };

  config = lib.mkIf config.machine.remoteAccess {
    services.openssh = {
      enable = true;
      settings = {
        PermitRootLogin = "no";
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
        AllowUsers = [ "piotr" ];
      };
    };
    assertions = [
      {
        assertion = access.keys != [ ] || access.keyFiles != [ ];
        message = "Set users.users.piotr.openssh.authorizedKeys before enabling remote administration.";
      }
    ];
  };
}
