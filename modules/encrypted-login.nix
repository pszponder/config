{
  config,
  lib,
  pkgs,
  ...
}:
let
  root = config.disko.devices.disk.main.content.partitions.system.content or { };
  interactiveRoot =
    (root.type or null) == "luks"
    && (root.content.mountpoint or null) == "/"
    && (root.askPassword or false);
in
lib.mkIf interactiveRoot {
  # The display manager starts piotr's session after disk unlock.
  services.displayManager.autoLogin = {
    enable = lib.mkDefault true;
    user = "piotr";
  };
  security.sudo.wheelNeedsPassword = true;

  boot = {
    plymouth = {
      enable = true;
      theme = "nixos-bar";
      themePackages = [
        (pkgs.runCommand "plymouth-theme-nixos-bar" { } ''
          theme="$out/share/plymouth/themes/nixos-bar"
          stock="${config.boot.plymouth.package}/share/plymouth/themes/spinner"
          mkdir -p "$theme"
          cp "$stock"/*.png "$theme/"
          cp ${pkgs.nixos-icons}/share/icons/hicolor/128x128/apps/nix-snowflake.png "$theme/watermark.png"

          # Keep Plymouth's native passphrase dialog and update screens.
          sed -e 's/^Name=Spinner$/Name=NixOS Bar/' \
              -e "s|^ImageDir=.*|ImageDir=$theme|" \
              -e 's/^WatermarkVerticalAlignment=.*/WatermarkVerticalAlignment=.35/' \
              -e 's/^DialogVerticalAlignment=.*/DialogVerticalAlignment=.62/' \
              -e 's/^ProgressBarForegroundColor=.*/ProgressBarForegroundColor=0x7ebae4/' \
              -e '/^\[two-step\]$/a ProgressBarWidth=240\nProgressBarHeight=6\nProgressBarVerticalAlignment=.62' \
              -e '/^\[boot-up\]$/a UseProgressBar=true' \
              "$stock/spinner.plymouth" > "$theme/nixos-bar.plymouth"
        '')
      ];
    };
    loader.timeout = lib.mkDefault 1;
    consoleLogLevel = 3;
    kernelParams = [
      "quiet"
      "plymouth.use-simpledrm"
      "systemd.show_status=false"
    ];
  };
}
