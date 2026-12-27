{ inputs, pkgs, ... }:
let
  system = pkgs.stdenv.hostPlatform.system;
  # Unstable currently fails cmake-format metadata checks and devenv’s libgit2 build.
  stablePkgs = inputs.nixpkgs-stable.legacyPackages.${system};
  # Select the agent packages built for this host’s architecture.
  llmAgents = inputs.llm-agents.packages.${system};
in
{
  # Program modules can configure behavior as well as install software.
  # For example, Neovim can provide the vi and vim commands.
  programs = {
    fish.enable = true;
    zsh.enable = true;
    neovim = {
      enable = true;
      viAlias = true;
      vimAlias = true;
    };
  };

  # Put tools needed on servers too in cli-tools.nix.
  # The additional packages below are for workstations.
  environment.systemPackages =
    with pkgs;
    (import ./cli-tools.nix pkgs)
    ++ [
      atuin
      bashInteractive
      bat
      bash-completion
      bash-language-server
      bubblewrap
      clang-tools
      llmAgents.claude-code
      stablePkgs.cmake-language-server
      llmAgents.codex
      delta
      stablePkgs.devenv
      direnv
      eza
      fd
      fzf
      gawk
      gcc
      gh
      gnumake
      llmAgents.herdr
      llmAgents.herdr-core
      jujutsu
      mise
      nix-direnv
      nix-zsh-completions
      nixd
      llmAgents.opencode2
      llmAgents.pi
      rom
      llmAgents.sandbox-runtime
      starship
      stow
      tmux
      tree-sitter
      vim
      zoxide
      # Installing plugins makes their files available. Your shell startup
      # configuration determines which ones are loaded.
      zsh-autosuggestions
      zsh-completions
      zsh-fzf-tab
      zsh-syntax-highlighting
      zsh-vi-mode
    ];
}
