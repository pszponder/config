{
  config,
  inputs,
  pkgs,
  ...
}:
let
  # For these machines system is "x86_64-linux". The ${system} below
  # uses that string as the name of the package set to look up.
  system = pkgs.stdenv.hostPlatform.system;
  llmAgents = inputs.llm-agents.packages.${system};
in
{
  # These graphical apps are available on both desktops.
  environment.systemPackages = with pkgs; [
    anomaly-hex
    discord
    flameshot
    ghostty
    glib.bin
    xdg-terminal-exec
    xdg-utils
    llmAgents.herdr-app
    libreoffice
    obsidian
    llmAgents.opencode2-desktop
    # VS Code cannot auto-detect GNOME Keyring under Umbriel.
    (
      if config.programs.umbriel.enable or false then
        vscode.override {
          commandLineArgs = "--password-store=gnome-libsecret";
        }
      else
        vscode
    )
    wl-clipboard
    zed-editor
  ];
}
