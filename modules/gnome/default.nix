{ pkgs, ... }: {
  imports = [
    ./preferences.nix
    ./keybindings.nix
  ];

  services = {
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
  environment.gnome.excludePackages = with pkgs; [
    gnome-tour
    gnome-user-docs
  ];

  environment.systemPackages = [
    pkgs.xdg-terminal-exec
  ];
}
