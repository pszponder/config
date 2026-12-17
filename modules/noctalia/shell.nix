{ inputs, lib, ... }: {
  imports = [ inputs.noctalia.nixosModules.default ];

  programs.noctalia = {
    enable = true;
    recommendedServices.enable = true;
    systemd = {
      enable = true;
      target = "umbriel-session.target";
    };
  };

  # Umbriel starts after graphical-session.target, so Noctalia cannot precede it.
  systemd.user.services.noctalia.before = lib.mkForce [ ];
}
