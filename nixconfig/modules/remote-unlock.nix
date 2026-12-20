{ config, lib, ... }:
let
  unlock = config.machine.storage == "ssh";
in
{
  options.machine.storage = lib.mkOption {
    type = lib.types.enum [
      "console"
      "ssh"
      "plain"
    ];
    default = "console";
    description = "Root storage layout. Both console and ssh use LUKS2. Plain stores data unencrypted.";
  };

  config = lib.mkIf unlock {
    assertions = [
      {
        assertion = config.boot.loader.supportsInitrdSecrets;
        message = "Remote unlock requires a bootloader that appends secrets outside the Nix store.";
      }
    ];
    boot.initrd.network = {
      enable = true;
      ssh = {
        enable = true;
        port = 2222;
        authorizedKeys = lib.mkDefault [ ];
        authorizedKeyFiles = lib.mkDefault [ ];
        hostKeys = [ "/etc/secrets/initrd/ssh_host_ed25519_key" ];
        extraConfig = ''
          DisableForwarding yes
          PermitUserRC no
          ForceCommand /bin/systemd-tty-ask-password-agent --query
        '';
      };
    };
  };
}
