{
  imports = [
    ./hardware-configuration.nix
    ./disk.nix
    ../../profiles/workstation.nix
    ../../modules/gnome
  ];
  system.stateVersion = "26.11";
}
