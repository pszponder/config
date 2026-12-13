{
  # The installer uses the LUKS passphrase as the initial account password.
  users.users.piotr = {
    isNormalUser = true;
    description = "Piotr";
    extraGroups = [
      "wheel"
      "docker"
      "networkmanager"
    ];
  };
}
