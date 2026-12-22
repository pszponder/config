{ inputs, lib, ... }: {
  # System defaults; users can override these in their own dconf database.
  programs.dconf.profiles.user.databases = [
    {
      settings = {
        "org/gnome/desktop/interface" = {
          color-scheme = "prefer-dark";
          clock-format = "12h";
          show-battery-percentage = true;
        };
        "org/gnome/settings-daemon/plugins/color" = {
          night-light-enabled = true;
          night-light-schedule-automatic = true;
        };
        # GNOME expects an unsigned integer for idle time and signed integers
        # for suspend timeouts. All three durations are measured in seconds.
        "org/gnome/desktop/session".idle-delay = lib.gvariant.mkUint32 300;
        "org/gnome/settings-daemon/plugins/power" = {
          idle-dim = true;
          power-saver-profile-on-low-battery = true;
          sleep-inactive-ac-type = "suspend";
          sleep-inactive-ac-timeout = lib.gvariant.mkInt32 900;
          sleep-inactive-battery-type = "suspend";
          sleep-inactive-battery-timeout = lib.gvariant.mkInt32 600;
        };
        "org/gnome/desktop/default-applications/terminal" = {
          exec = "ghostty";
          exec-arg = "-e";
        };
        # Keep nine workspaces available for the numbered shortcuts.
        "org/gnome/mutter".dynamic-workspaces = false;
        "org/gnome/desktop/wm/preferences".num-workspaces = lib.gvariant.mkInt32 9;
        "org/gnome/shell" = {
          always-show-log-out = true;
          # GNOME identifies favorites by their .desktop filenames.
          favorite-apps = [
            "org.gnome.Nautilus.desktop"
            "com.mitchellh.ghostty.desktop"
            "code.desktop"
            "md.obsidian.Obsidian.desktop"
            "discord.desktop"
          ];
        };
        "org/gnome/desktop/background" = {
          # Inserting a local path into a string copies the image into the Nix
          # store so the wallpaper remains available outside this checkout.
          picture-uri = "file://${inputs.theme-wallpapers}/catppuccin-latte/backgrounds/catppuccin-latte.png";
          picture-uri-dark = "file://${inputs.theme-wallpapers}/catppuccin-mocha/backgrounds/catppuccin-mocha.png";
          picture-options = "zoom";
        };
      };
    }
  ];
}
