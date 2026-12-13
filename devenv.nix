{
  # devenv supplies packages (pkgs) and helper functions (lib).
  # The ellipsis accepts any other arguments without naming them.
  pkgs,
  lib,
  ...
}:

let
  # Both shell hooks reuse this pattern. Two backslashes in a Nix
  # quoted string give the regular expression one literal backslash.
  bashFiles = "\\.(sh|bash)$";
in
{
  # These tools are for working on this repository inside devenv.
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
      # getExe gives the full path to the executable in the Nix store.
      entry = "${lib.getExe pkgs.oxfmt} --write";
      files = "\\.(md|json|ya?ml|toml)$";
      types = [ "file" ];
    };
    # mkForce overrides the hook’s usual file type filter so the shared
    # filename pattern also covers scripts without a shebang.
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
    # Betterleaks asks Git for the staged changes itself, so the hook
    # runs once without a list of filenames.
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

  # In a multiline Nix string, ''${ passes a literal ${ to Bash.
  # That lets Bash read the existing NIX_CONFIG when the shell starts.
  enterShell = ''
    export NIX_CONFIG="''${NIX_CONFIG:-}
    extra-experimental-features = nix-command flakes"
    echo "NixOS configuration development environment"
  '';
}
