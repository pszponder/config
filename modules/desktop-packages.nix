{ inputs, pkgs, ... }:
let
  system = pkgs.stdenv.hostPlatform.system;
  llmAgents = inputs.llm-agents.packages.${system};
in
{
  programs.firefox.enable = true;

  # These graphical apps are available on both GNOME and COSMIC.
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
    vscode
    wl-clipboard
    zed-editor
  ];
}
