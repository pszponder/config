{
  config,
  inputs,
  lib,
  ...
}:
let
  inherit (config.services.displayManager) autoLogin;
in
{
  imports = [ inputs.noctalia-greeter.nixosModules.default ];

  services.displayManager.noctalia-greeter = {
    enable = true;
    settings.session.default = "Umbriel";
  };

  # Follow encrypted-login.nix for the first session. After logout greetd
  # runs the default session supplied by Noctalia Greeter.
  services.greetd.settings.initial_session = lib.mkIf autoLogin.enable {
    inherit (autoLogin) user;
    command = "${config.programs.umbriel.package}/bin/start-umbriel";
  };
}
