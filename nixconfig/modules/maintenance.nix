{
  # Weekly cleanup leaves flake updates under manual control.
  nix.gc = {
    # Garbage collection frees store paths once nothing retained refers
    # to them. Older generations can otherwise keep packages alive.
    automatic = true;
    dates = "weekly";
    # Keep recent generations; live build and development roots remain protected.
    options = "--delete-older-than 30d";
  };
  # Deduplicate the retained paths after the weekly cleanup window.
  nix.optimise = {
    automatic = true;
    dates = [ "Tue 03:45" ];
  };
}
