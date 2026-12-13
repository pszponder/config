{
  # Start with the shared workstation profile and add this host’s modules.
  # GNOME settings and shortcuts live under modules/gnome/.
  imports = [
    ../../profiles/workstation.nix
    ../../modules/gnome
  ];
  # Keep the original installation version when updating nixpkgs.
  # This selects compatibility defaults for stored data and services.
  system.stateVersion = "26.11";
}
