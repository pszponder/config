{ inputs, lib, ... }: {
  imports = [ inputs.umbriel.nixosModules.default ];

  programs.umbriel.enable = true;
  programs.xwayland.enable = true;

  # Preserve the matching upstream bindings and use our installed applications.
  environment.etc."xdg/umbriel/config.toml".text =
    lib.replaceStrings [ "spawn kitty" ] [ "spawn ghostty" ]
      (builtins.readFile "${inputs.umbriel}/examples/config.toml");
}
