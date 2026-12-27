{
  # Start with the shared workstation profile and add this host’s modules.
  # Keyboard remapping and fingerprint support are local to tpx1.
  imports = [
    ../../profiles/workstation.nix
    ../../modules/noctalia
    ../../modules/podman.nix
    ../../modules/virtualisation.nix
    ../../modules/printing
    ../../modules/kanata
    ../../modules/fingerprint.nix
  ];
  # Keep the original installation version when updating nixpkgs.
  # This selects compatibility defaults for stored data and services.
  system.stateVersion = "26.11";
}
