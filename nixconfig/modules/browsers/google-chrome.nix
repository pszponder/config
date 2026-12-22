{
  config,
  lib,
  pkgs,
  ...
}:
{
  programs.google-chrome = {
    enable = true;
    extensions = [
      "ddkjiahejlhfcafbddmgiahcphecmpfh" # uBlock Origin Lite
      "nngceckbapebfimnlniiiahkandclblb" # Bitwarden
      "nljkibfhlpcnanjgbnlnbjecgicbjkge" # DownThemAll!
      "ponfpcnoihfmfllpaingbgckeeldkhle" # Enhancer for YouTube
      "chphlpgkkbolifaimnlloiipkdnihall" # OneTab
      "eimadpbcbfnmbkopoojfekhnkhdbieeh" # Dark Reader
      "dbepggeogbaibhgnhhndojpepiihcmeb" # Vimium
    ];
    policies.SiteSearchSettings = import ./search-engines.nix;
  };

  # The Noctalia template writes this machine-wide policy in place. Keep
  # nixos.json immutable and preserve the last color across activations.
  systemd.tmpfiles.settings."10-noctalia-chrome" =
    lib.mkIf (config.environment.etc ? "dotfiles/noctalia")
      {
        "/etc/opt/chrome/policies/managed/noctalia-color.json".f = {
          user = "piotr";
          group = "users";
          mode = "0644";
          argument = "{}";
        };
      };

  # Chrome stores the tab layout per profile and writes it back on exit.
  systemd.user.services.chrome-vertical-tabs = {
    description = "Collapse Chrome vertical tabs and expand them on hover";
    wantedBy = [ "default.target" ];
    before = [ "graphical-session-pre.target" ];
    serviceConfig.Type = "oneshot";
    path = [ pkgs.jq ];
    script = ''
      # Update idle Chrome profiles atomically so a running browser cannot overwrite the edit.
      main() {
        chrome="''${XDG_CONFIG_HOME:-$HOME/.config}/google-chrome"
        [[ ! -L "$chrome/SingletonLock" ]] || exit 0

        layout='{"enabled":true,"collapsed_state":true,"expand_on_hover":true}'
        for prefs in "$chrome"/{Default,Profile\ *}/Preferences; do
          [[ -f "$prefs" ]] || continue
          jq -e --argjson layout "$layout" '(.vertical_tabs // {}) | contains($layout)' "$prefs" >/dev/null && continue
          tmp=$(mktemp "$prefs.XXXXXX")
          trap 'rm -f "$tmp"' EXIT
          jq -ce --argjson layout "$layout" '.vertical_tabs += $layout' "$prefs" > "$tmp"
          mv "$tmp" "$prefs"
        done
      }

      main "$@"
    '';
  };
}
