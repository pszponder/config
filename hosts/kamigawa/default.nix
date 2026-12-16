{
  # Start with the shared workstation profile and add this host’s modules.
  imports = [
    ../../profiles/workstation.nix
    ../../modules/noctalia
  ];
  # Keep the original installation version when updating nixpkgs.
  # This selects compatibility defaults for stored data and services.
  system.stateVersion = "26.11";
}
