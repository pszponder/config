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
      server = c.machine.role == "server";
      ssh = c.services.openssh;
      early = c.boot.initrd.network.ssh;
      # Each named expression should evaluate to true. && requires both
      # sides to pass and ! reverses a boolean.
      checks = {
        storageLayout =
          if c.machine.storage == "plain" then
            server && root.type == "filesystem" && root.format == "ext4" && root.mountpoint == "/"
          else
            root.type == "luks"
            && root.askPassword
            &&
              root.extraFormatArgs == [
                "--type"
                "luks2"
              ]
            && c.fileSystems."/".device == "/dev/mapper/${root.name}";
        earlyAccess =
          if c.machine.storage == "ssh" then
            server
            && early.enable
            && early.port == 2222
            && (early.authorizedKeys != [ ] || early.authorizedKeyFiles != [ ])
            && lib.hasInfix "DisableForwarding yes" early.extraConfig
            && lib.hasInfix "ForceCommand /bin/systemd-tty-ask-password-agent --query" early.extraConfig
          else
            !early.enable;
        # Every sudo rule asks for a password except one: the theme command's
        # browser colour helper (modules/browsers/theme-policy.nix), for wheel,
        # as root, with exactly one six-digit hex argument. The whole rendered
        # line must match, so a wider rule still fails.
        passwordProtectedSudo =
          let
            themePolicyRule = "%wheel  ALL=(root)    NOPASSWD: /run/current-system/sw/bin/theme-browser-policy [0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]";
            passwordless = lib.filter (lib.hasInfix "NOPASSWD") (
              lib.splitString "\n" c.security.sudo.configFile
            );
          in
          c.security.sudo.enable
          && c.security.sudo.wheelNeedsPassword
          && lib.all (line: line == themePolicyRule) passwordless;
        consoleAutoLogin =
          c.services.displayManager.autoLogin.enable
          -> (!server && c.machine.storage == "console" && root.type == "luks" && root.askPassword);
        bootMenu = c.boot.loader.systemd-boot.configurationLimit == 5;
        firewallInterfaces =
          firewall.trustedInterfaces == [ "lo" ]
          &&
            firewall.interfaces == lib.optionalAttrs (!server) {
              # Podman serves DNS only on its container bridges.
              "podman+" = {
                allowedTCPPorts = [ 53 ];
                allowedUDPPorts = [ 53 ];
                allowedTCPPortRanges = [ ];
                allowedUDPPortRanges = [ ];
              };
            };
        firewallEnabled =
          firewall.enable
          && firewall.allowedTCPPorts == lib.optional c.machine.remoteAccess 22
          && firewall.allowedUDPPorts == [ ]
          && firewall.allowedTCPPortRanges == [ ]
          && firewall.allowedUDPPortRanges == [ ];
        administrator = user.isNormalUser && builtins.elem "wheel" user.extraGroups;
        noPermanentLibvirt =
          !(builtins.elem "libvirtd" user.extraGroups)
          && !(builtins.elem "piotr" (c.users.groups.libvirtd.members or [ ]));
        signedDeployments = c.nix.settings.require-sigs && c.nix.settings.trusted-users == [ "root" ];
        remoteAccess =
          if c.machine.remoteAccess then
            ssh.enable
            && ssh.settings.PermitRootLogin == "no"
            && !ssh.settings.PasswordAuthentication
            && !ssh.settings.KbdInteractiveAuthentication
            && ssh.settings.AllowUsers == [ "piotr" ]
            && (user.openssh.authorizedKeys.keys != [ ] || user.openssh.authorizedKeys.keyFiles != [ ])
          else
            !server && !ssh.enable;
      }
      // (
        if server then
          {
            headless =
              !c.services.displayManager.autoLogin.enable
              && !c.services.xserver.enable
              && !c.services.printing.enable
              && !c.networking.networkmanager.enable;
          }
        else
          {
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
          }
      );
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
