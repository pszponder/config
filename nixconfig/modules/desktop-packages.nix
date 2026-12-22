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
  systemd.user.services.xdg-user-dirs = {
    description = "Update standard XDG user directories";
    wantedBy = [ "graphical-session.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.xdg-user-dirs}/bin/xdg-user-dirs-update";
    };
  };

  # These graphical apps are available on both desktops.
  environment.systemPackages = with pkgs; [
    anomaly-hex
    discord
    flameshot
    ghostty
    glib.bin
    xdg-terminal-exec
    xdg-user-dirs
    xdg-utils
    llmAgents.herdr-app
    libreoffice
    loupe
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
    python3 # LibreOffice theme color conversion
    zip # LibreOffice theme extension packaging
    zed-editor
  ];
}
