{ pkgs, ... }: {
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
    # The ISO installer reads these settings before evaluating the host.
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
