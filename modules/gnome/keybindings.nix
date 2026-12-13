{ lib, pkgs, ... }:
let
  # Super+number selects a workspace. Add Shift to move the window there.
  # range includes both endpoints. map converts each number to text
  # so it can be inserted into key names and shortcuts.
  workspaceNumbers = map toString (lib.range 1 9);
  # An empty list disables a shortcut. Specify its element type because
  # dconf cannot infer a string array from an empty list.
  emptyBindings = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
in
{
  programs.dconf.profiles.user.databases = [
    {
      settings = {
        # The // operators below combine sets of keybindings. genAttrs builds
        # one entry per generated name, such as switch-to-workspace-1.
        "org/gnome/desktop/wm/keybindings" = {
          close = [ "<Super>w" ];
          maximize = emptyBindings;
          toggle-maximized = [ "<Super>m" ];
          # Free Super+H for tiling.
          minimize = [ "<Super><Shift>m" ];
        }
        // lib.genAttrs (map (n: "switch-to-workspace-${n}") workspaceNumbers) (key: [
          "<Super>${lib.removePrefix "switch-to-workspace-" key}"
        ])
        // lib.genAttrs (map (n: "move-to-workspace-${n}") workspaceNumbers) (key: [
          "<Super><Shift>${lib.removePrefix "move-to-workspace-" key}"
        ]);
        "org/gnome/mutter/keybindings" = {
          toggle-tiled-left = [ "<Super>h" ];
          toggle-tiled-right = [ "<Super>l" ];
        };
        # Clear GNOME’s Super+number app shortcuts to avoid conflicts.
        # The _ argument below means the function ignores the key name.
        "org/gnome/shell/keybindings" = {
          show-screenshot-ui = emptyBindings;
          toggle-message-tray = [ "<Super>v" ];
        }
        // lib.genAttrs (map (n: "switch-to-application-${n}") workspaceNumbers) (_: emptyBindings);
        "org/gnome/settings-daemon/plugins/media-keys" = {
          home = [ "<Super>f" ];
          www = [
            "<Super><Shift>Return"
            "<Super>b"
          ];
          screensaver = [ "<Control><Alt>Delete" ];
          logout = emptyBindings;
          # Register each path here and define its command and shortcut below.
          custom-keybindings = [
            "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/terminal/"
            "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/flameshot/"
          ];
        };
        "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/flameshot" = {
          name = "Take screenshot with Flameshot";
          command = "${pkgs.flameshot}/bin/flameshot gui";
          binding = "Print";
        };
        "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/terminal" = {
          name = "Launch default terminal";
          command = "${pkgs.xdg-terminal-exec}/bin/xdg-terminal-exec";
          binding = "<Super>Return";
        };
      };
    }
  ];
}
