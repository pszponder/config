{ lib, pkgs, ... }:
let
  role = lib.removeSuffix "\n" (builtins.readFile ../hosts/probe/role);
in
{
  imports = [
    (../profiles + "/${role}.nix")
  ]
  ++ lib.optional (role == "workstation") ../modules/noctalia;
  # Keep the real login stack while excluding large app bundles and hardware services.
  disabledModules = [
    ../modules/packages.nix
    ../modules/desktop-packages.nix
    ../modules/browsers
    ../modules/webapps
    ../modules/printing
    ../modules/virtualisation.nix
  ];
  environment.systemPackages = lib.mkIf (role == "workstation") (
    import ../modules/cli-tools.nix pkgs
  );
  system.stateVersion = "26.11";
  machine.remoteAccess = true;
  users.users.piotr.openssh.authorizedKeys.keyFiles = [ ../hosts/probe/admin.pub ];
  boot.kernelParams = [ "console=ttyS0" ];
  boot.plymouth.enable = lib.mkForce false;
  nixpkgs.flake.setFlakeRegistry = false;
  nixpkgs.flake.setNixPath = false;
  environment.sessionVariables.WLR_RENDERER = "pixman";
}
