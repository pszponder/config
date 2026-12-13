{ inputs, pkgs, ... }:
let
  system = pkgs.stdenv.hostPlatform.system;
  llmAgents = inputs.llm-agents.packages.${system};
in
{
  programs.firefox.enable = true;

  environment.systemPackages = with pkgs; [
    anomaly-hex
    discord
    flameshot
    ghostty
    google-chrome
    llmAgents.herdr-app
    libreoffice
    obsidian
    llmAgents.opencode2-desktop
    # t3code
    vscode
    wl-clipboard
    zed-editor
  ];
}
