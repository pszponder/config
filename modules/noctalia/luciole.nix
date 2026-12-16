{ inputs, ... }: {
  imports = [ inputs.luciole.nixosModules.default ];

  programs.luciole.enable = true;
  xdg.mime.defaultApplications."inode/directory" = "dev.noctalia.luciole.desktop";
}
