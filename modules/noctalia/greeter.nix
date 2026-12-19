{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  inherit (config.services.displayManager) autoLogin;
in
{
  imports = [ inputs.noctalia-greeter.nixosModules.default ];

  services = {
    displayManager.noctalia-greeter = {
      passwordless-sync-users = [ "piotr" ];
      enable = true;
      settings.session.default = "Umbriel";
    };

    # Follow encrypted-login.nix for the first session. After logout greetd
    # runs the default session supplied by Noctalia Greeter.
    greetd = {
      settings.initial_session = lib.mkIf autoLogin.enable {
        inherit (autoLogin) user;
        command = "${config.programs.umbriel.package}/bin/start-umbriel";
      };

      # greetd 0.10.3 skips PAM authentication and ignores initial_session.service
      # for auto-login. Keep the greeter and interactive logins on their own paths.
      package = lib.mkIf autoLogin.enable (
        pkgs.greetd.overrideAttrs (old: {
          postPatch = (old.postPatch or "") + ''
            substituteInPlace greetd/src/context.rs \
              --replace-fail 'SessionClass::User, user, &self.pam_service, cmd' \
                             'SessionClass::User, user, "greetd-autologin", cmd' \
              --replace-fail '                false,' \
                             '                service == "greetd-autologin",'
          '';
        })
      );

    };
  };

  systemd.services.greetd.serviceConfig.KeyringMode = lib.mkIf autoLogin.enable (
    lib.mkForce "inherit"
  );

  # The login keyring must have the same password as the LUKS volume.
  # Missing or expired boot credentials must never block desktop startup.
  security.pam.services.greetd-autologin = lib.mkIf autoLogin.enable {
    text = ''
      auth requisite ${pkgs.pam}/lib/security/pam_rootok.so
      auth requisite ${pkgs.pam}/lib/security/pam_succeed_if.so user = ${autoLogin.user}
      auth optional ${config.systemd.package}/lib/security/pam_systemd_loadkey.so
      auth optional ${pkgs.gnome-keyring}/lib/security/pam_gnome_keyring.so
      account include login
      session include login
    '';
  };
}
