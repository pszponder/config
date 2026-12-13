{
  # The installer sets the login password interactively after installation.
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
