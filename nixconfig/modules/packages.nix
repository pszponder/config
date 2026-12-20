{ inputs, pkgs, ... }:
let
  system = pkgs.stdenv.hostPlatform.system;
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

  # Add shared command-line tools here. Each list item is a package,
  # so write git without quotes. Nix lists use whitespace between items.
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
      cmake-language-server
      llmAgents.codex
      delta
      devenv
      direnv
      eza
      fd
      fzf
      gawk
      gcc
      gh
      llmAgents.herdr
      llmAgents.herdr-core
      jujutsu
      just
      mise
      nix-direnv
      nix-zsh-completions
      nixd
      llmAgents.opencode2
      llmAgents.pi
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
