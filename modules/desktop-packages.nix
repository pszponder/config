{ inputs, pkgs, ... }:
let
  # For these machines system is "x86_64-linux". The ${system} below
  # uses that string as the name of the package set to look up.
  system = pkgs.stdenv.hostPlatform.system;
  llmAgents = inputs.llm-agents.packages.${system};
in
{
  # Enabling the Firefox module also lets desktop modules set preferences.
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
