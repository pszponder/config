{
  imports = [
    # The installer generates hardware settings and the target disk ID.
    ./hardware-configuration.nix
    ./disk.nix
    ../../profiles/workstation.nix
    ../../modules/gnome
  ];
  # Keep the original installation version when updating nixpkgs.
  system.stateVersion = "26.11";
}
