{
  pkgs,
  lib,
  ...
}:

let
  bashFiles = "\\.sh$|^dots/(bash/bashrc|bin/sshkeygen|shell/aliases)$";
in
{
  # https://devenv.sh/packages/
  packages = [
    pkgs.betterleaks
    pkgs.deadnix
    pkgs.git
    pkgs.nixfmt
    pkgs.prettier
    pkgs.shellcheck
    pkgs.shfmt
    pkgs.statix
    pkgs.zsh
    pkgs.taplo
  ];

  git-hooks.hooks = {
    zsh-syntax = {
      enable = true;
      name = "Zsh syntax";
      entry = "${pkgs.zsh}/bin/zsh -n";
      files = "^dots/zsh/zshrc$";
      types = lib.mkForce [ "file" ];
    };
    nixfmt.enable = true;
    statix.enable = true;
    deadnix.enable = true;
    prettier = {
      enable = true;
      files = "\\.(md|json|ya?ml)$";
    };
    taplo.enable = true;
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
}
