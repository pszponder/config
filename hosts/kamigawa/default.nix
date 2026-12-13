{
  imports = [
    ../../profiles/workstation.nix
    ../../modules/gnome
  ];
  # Keep the original installation version when updating nixpkgs.
  system.stateVersion = "26.11";
}
