{ config, lib, ... }:
{
  # The USB installer provisions the initial account password after installation.
  users.users.piotr = {
    isNormalUser = true;
    description = "Piotr";
    # wheel grants access to sudo. networkmanager allows the user to
    # manage network connections.
    extraGroups = [ "wheel" ] ++ lib.optional config.networking.networkmanager.enable "networkmanager";
  };
}
