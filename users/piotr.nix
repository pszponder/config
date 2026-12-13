{
  # The installer uses the LUKS passphrase as the initial account password.
  users.users.piotr = {
    isNormalUser = true;
    description = "Piotr";
    # wheel grants access to sudo. networkmanager allows the user to
    # manage network connections.
    extraGroups = [
      "wheel"
      "networkmanager"
    ];
  };
}
