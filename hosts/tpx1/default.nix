{
  imports = [
    ../../profiles/workstation.nix
    ../../modules/cosmic.nix
    ../../modules/kanata
    ../../modules/fingerprint.nix
  ];
  # Keep the original installation version when updating nixpkgs.
  system.stateVersion = "26.11";
}
