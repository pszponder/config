{ pkgs, ... }: {
  imports = [
    ./preferences.nix
    ./keybindings.nix
  ];

  services = {
    # GDM handles the login screen and starts the GNOME session.
    displayManager.gdm.enable = true;
    desktopManager.gnome.enable = true;
    gnome.core-developer-tools.enable = false;
    gnome.games.enable = false;
    xserver.xkb = {
      layout = "us";
      variant = "";
    };
  };

  # The imported preferences and shortcuts use the system dconf database.
  programs.dconf.enable = true;
  # Omit these apps from the package selection supplied by GNOME.
  environment.gnome.excludePackages = with pkgs; [
    gnome-tour
    gnome-user-docs
  ];

  environment.systemPackages = [
    # Super+Return uses this helper to launch the preferred terminal.
    pkgs.xdg-terminal-exec
  ];
}
