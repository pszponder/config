{ nixpkgs, configurations }:
let
  inherit (nixpkgs) lib;
  pkgs = nixpkgs.legacyPackages.x86_64-linux;
  checkHost =
    name: host:
    let
      # Read the final option values after all host modules have merged.
      c = host.config;
      user = c.users.users.piotr;
      root = c.disko.devices.disk.main.content.partitions.system.content;
      firewall = c.networking.firewall;
      cups = c.services.printing;
      # Each named expression should evaluate to true. && requires both
      # sides to pass and ! reverses a boolean.
      checks = {
        encryptedRoot =
          root.type == "luks"
          && root.askPassword
          &&
            root.extraFormatArgs == [
              "--type"
              "luks2"
            ]
          && c.fileSystems."/".device == "/dev/mapper/${root.name}";
        passwordProtectedSudo = c.security.sudo.enable && c.security.sudo.wheelNeedsPassword;
        sshDisabled = !c.services.openssh.enable;
        firewallEnabled =
          firewall.enable
          && firewall.allowedTCPPorts == [ ]
          && firewall.allowedUDPPorts == [ ]
          && firewall.allowedTCPPortRanges == [ ]
          && firewall.allowedUDPPortRanges == [ ];
        localPrinting =
          !c.services.avahi.enable
          && lib.hasInfix "TrustOnFirstUse No" cups.clientConf
          && lib.hasInfix "ValidateCerts Yes" cups.clientConf
          && lib.hasInfix "ipps://printer.home.arpa:443/ipp/print" c.systemd.services.setup-brother-printer.script
          && !cups.openFirewall
          && !cups.defaultShared
          && !cups.browsed.enable
          && cups.listenAddresses == [ "localhost:631" ];
        rootlessContainers =
          c.virtualisation.podman.enable
          && !c.virtualisation.docker.enable
          && !c.systemd.sockets.podman.enable
          && !c.virtualisation.podman.dockerSocket.enable
          && user.autoSubUidGidRange
          &&
            lib.intersectLists user.extraGroups [
              "docker"
              "podman"
            ] == [ ];
      };
    in
    # Keep only failed checks and label each one with its host name.
    map (key: "${name}: ${key}") (builtins.attrNames (lib.filterAttrs (_: ok: !ok) checks));
  # Run checkHost for each host and flatten the lists into one report.
  failures = lib.concatLists (lib.mapAttrsToList checkHost configurations);
in
assert lib.assertMsg (configurations != { }) "No hosts to check";
assert lib.assertMsg (
  failures == [ ]
) "Security checks failed for ${lib.concatStringsSep ", " failures}";
# A flake check needs a build output. If the assertions pass, this
# small text file lists the hosts that were checked.
pkgs.writeText "security-checks" (lib.concatStringsSep "\n" (builtins.attrNames configurations))
