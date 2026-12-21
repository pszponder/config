{ inputs, ... }: {
  imports = [ inputs.luciole.nixosModules.default ];

  programs.luciole.enable = true;
  services.gvfs.enable = true;
  xdg.mime.defaultApplications."inode/directory" = "dev.noctalia.luciole.desktop";
}
