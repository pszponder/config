{ lib, pkgs, ... }: {
  # mkDefault gives this setting lower priority than an ordinary assignment.
  i18n.defaultLocale = lib.mkDefault "en_US.UTF-8";

  # with makes names like jetbrains-mono available here as shorthand
  # for pkgs.nerd-fonts.jetbrains-mono.
  fonts.packages = with pkgs.nerd-fonts; [
    caskaydia-cove
    caskaydia-mono
    jetbrains-mono
    symbols-only
  ];

  # These settings configure Nix itself on the installed machine.
  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    # Keep these caches and signing keys in sync with install.sh.
    extra-substituters = [
      "https://cache.numtide.com"
      "https://noctalia.cachix.org"
    ];
    extra-trusted-public-keys = [
      "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
    ];
  };
  # Allow packages with restrictive licenses, including Google Chrome.
  nixpkgs.config.allowUnfree = true;
}
