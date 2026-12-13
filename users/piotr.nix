{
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
