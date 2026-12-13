{ pkgs, ... }: {
  # Ghostty is installed by the shared desktop package list.
  environment.cosmic.excludePackages = [ pkgs.cosmic-term ];

  services = {
    desktopManager.cosmic.enable = true;
    displayManager.cosmic-greeter.enable = true;
    system76-scheduler.enable = true;
  };

  programs.firefox.preferences."widget.gtk.libadwaita-colors.enabled" = false;
}
