{ pkgs, ... }: {
  # Ghostty is installed by the shared desktop package list.
  environment.cosmic.excludePackages = [ pkgs.cosmic-term ];

  services = {
    # The greeter handles sign-in and COSMIC provides the desktop session.
    desktopManager.cosmic.enable = true;
    displayManager.cosmic-greeter.enable = true;
    system76-scheduler.enable = true;
  };

  # Quotes keep the dots inside the Firefox preference name. Outside
  # quotes, dots separate nested Nix settings.
  programs.firefox.preferences."widget.gtk.libadwaita-colors.enabled" = false;
}
