{ inputs, ... }: {
  imports = [ inputs.umbriel.nixosModules.default ];

  programs.umbriel.enable = true;
  programs.xwayland.enable = true;

  # The user config is deployed by mise from the dotfiles repo.
  # environment.etc."xdg/umbriel/config.toml".text =
  #   lib.replaceStrings [ "spawn kitty" ] [ "spawn ghostty" ]
  #     (builtins.readFile "${inputs.umbriel}/examples/config.toml");
}
