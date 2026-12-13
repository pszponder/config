{
  pkgs,
  lib,
  ...
}:

let
  bashFiles = "\\.(sh|bash)$";
in
{
  packages = with pkgs; [
    betterleaks
    bubblewrap
    deadnix
    git
    just
    nixfmt
    oxfmt
    shfmt
    shellcheck
    statix
  ];

  # Leave the output of nixos-generate-config untouched.
  git-hooks.excludes = [ "^hosts/[^/]+/hardware-configuration\\.nix$" ];
  git-hooks.hooks = {
    nixfmt.enable = true;
    statix = {
      enable = true;
      args = [
        "--ignore"
        "hosts/*/hardware-configuration.nix"
      ];
    };
    deadnix.enable = true;
    oxfmt = {
      enable = true;
      name = "Oxfmt";
      entry = "${lib.getExe pkgs.oxfmt} --write";
      files = "\\.(md|json|ya?ml|toml)$";
      types = [ "file" ];
    };
    shfmt = {
      enable = true;
      files = bashFiles;
      types = lib.mkForce [ "file" ];
      args = [
        "-ln"
        "bash"
      ];
    };
    shellcheck = {
      enable = true;
      files = bashFiles;
      types = lib.mkForce [ "file" ];
      args = [ "--shell=bash" ];
    };
    betterleaks-commit = {
      enable = true;
      name = "Betterleaks staged secrets";
      entry = "${pkgs.betterleaks}/bin/betterleaks git --pre-commit --staged --redact --no-banner .";
      stages = [ "pre-commit" ];
      pass_filenames = false;
      always_run = true;
    };
    betterleaks-push = {
      enable = true;
      name = "Betterleaks pushed history";
      entry = "${pkgs.writeShellScript "check-pushed-secrets" ''
        exec ${pkgs.betterleaks}/bin/betterleaks git --redact --no-banner --log-opts="''${PRE_COMMIT_TO_REF:?Missing pushed commit}" .
      ''}";
      stages = [ "pre-push" ];
      pass_filenames = false;
      always_run = true;
    };
  };

  enterShell = ''
    export NIX_CONFIG="''${NIX_CONFIG:-}
    extra-experimental-features = nix-command flakes"
    echo "NixOS configuration development environment"
  '';
}
