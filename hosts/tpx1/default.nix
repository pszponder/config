{
  imports = [
    ./hardware-configuration.nix
    ../../profiles/workstation.nix
    ../../modules/cosmic.nix
    ../../modules/kanata
    ../../modules/fingerprint.nix
  ];
  system.stateVersion = "26.11";
}
