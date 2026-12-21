{
  inputs,
  machine,
  name,
}:
let
  inherit (machine) config pkgs;
  disks = config.disko.devices.disk;
  inherit (config.machine) storage;
  disk = disks.main.device;
  # Only the installation script needs a temporary key file.
  installer =
    if storage == "plain" then
      machine
    else
      machine.extendModules {
        modules = [
          {
            disko.devices.disk.main.content.partitions.system.content.passwordFile = "/run/nixconfig/disk.key";
          }
        ];
      };
  checked = pkgs.writeShellScript "checked-disko" ''
    set -euo pipefail
    # Recheck the live disk immediately before handing control to Disko.
    main() {
      source ${./disk-checks.sh}
      host=${pkgs.lib.escapeShellArg name}
      disk=${pkgs.lib.escapeShellArg disk}
      device=$(readlink -f "$disk")
      check_target "$host" "$disk" "$device"
      exec ${installer.config.system.build.diskoScript}
    }

    main "$@"
  '';
in
assert builtins.attrNames disks == [ "main" ];
assert builtins.match "/dev/disk/by-id/[a-zA-Z0-9_.:+-]+" disk != null;
assert config.networking.hostName == name;
pkgs.linkFarm "install-${name}" {
  disko = checked;
  system = config.system.build.toplevel;
  metadata = pkgs.writeText "target.json" (
    builtins.toJSON {
      inherit storage disk;
      inherit (config.machine) remoteAccess;
    }
  );
  anywhere = import ./anywhere.nix { inherit inputs; };
}
