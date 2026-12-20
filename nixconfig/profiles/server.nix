{ pkgs, ... }:
{
  imports = [ ./common.nix ];
  machine.role = "server";
  machine.remoteAccess = true;
  environment.systemPackages = import ../modules/cli-tools.nix pkgs;
}
