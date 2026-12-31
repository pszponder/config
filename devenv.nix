# Shared development tools and Git checks for both configuration trees.
# Enter with devenv shell at the repository root.
{
  pkgs,
  lib,
  ...
}:

let
  # Treat all files directly under dots/bin as Bash scripts.
  bashFiles = "\\.(sh|bash)$|^dotfiles/dots/(bash/bashrc|bin/[^/]+|shell/aliases(-(bat|eza))?)$";
in
{
  # https://devenv.sh/packages/
  # Use the host mise from bootstrap. This nixpkgs pin lacks --prune-dotfiles.
  packages = with pkgs; [
    betterleaks
    bubblewrap
    deadnix
    fish
    git
    jq
    just
    nixfmt
    oxfmt
    perl
    python3
    qemu_kvm
    shellcheck
    shfmt
    statix
    zsh
  ];

  git-hooks.excludes = [ "^nixconfig/hosts/[^/]+/hardware-configuration\\.nix$" ];
  git-hooks.hooks = {
    fish-syntax = {
      enable = true;
      name = "Fish syntax";
      entry = "${pkgs.writeShellScript "check-fish-syntax" ''
        # Check each Fish file separately so every argument is parsed as a script.
        main() {
          for file in "$@"; do
            ${lib.getExe pkgs.fish} --no-execute "$file" || exit 1
          done
        }

        main "$@"
      ''}";
      files = "\\.fish$";
      types = lib.mkForce [ "file" ];
    };
    zsh-syntax = {
      enable = true;
      name = "Zsh syntax";
      entry = "${pkgs.zsh}/bin/zsh -n";
      files = "^dotfiles/dots/zsh/zshrc$";
      types = lib.mkForce [ "file" ];
    };
    nixfmt.enable = true;
    statix = {
      enable = true;
      args = [
        "--ignore"
        "nixconfig/hosts/*/hardware-configuration.nix"
      ];
    };
    deadnix.enable = true;
    oxfmt = {
      enable = true;
      name = "Oxfmt";
      entry = "${lib.getExe pkgs.oxfmt} --write";
      types = [ "file" ];
      files = "\\.(md|json|ya?ml|toml)$";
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
        # Scan the pushed revision and keep matched values out of the hook output.
        main() {
          exec ${pkgs.betterleaks}/bin/betterleaks git --redact --no-banner --log-opts="''${PRE_COMMIT_TO_REF:?Missing pushed commit}" .
        }

        main "$@"
      ''}";
      stages = [ "pre-push" ];
      pass_filenames = false;
      always_run = true;
    };
  };
  enterShell = ''
    export NIX_CONFIG="''${NIX_CONFIG:-}
    extra-experimental-features = nix-command flakes"
    echo "Configuration development environment"
  '';
}
