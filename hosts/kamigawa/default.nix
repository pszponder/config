{
  imports = [
    ./hardware-configuration.nix
    ../../profiles/workstation.nix
    ../../modules/gnome
  ];
  system.stateVersion = "26.11";
}
