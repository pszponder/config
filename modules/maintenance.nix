{
  # Weekly cleanup leaves flake updates under manual control.
  nix.gc = {
    automatic = true;
    dates = "weekly";
    # Keep recent generations; live build and development roots remain protected.
    options = "--delete-older-than 30d";
  };
}
