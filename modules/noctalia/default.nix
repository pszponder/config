{
  imports = [
    ./umbriel.nix
    ./shell.nix
    ./greeter.nix
    ./luciole.nix
  ];

  services.gnome.gnome-keyring.enable = true;
}
