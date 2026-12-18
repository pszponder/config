{ pkgs, ... }:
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

  # Chrome stores the tab layout per profile and writes it back on exit.
  systemd.user.services.chrome-vertical-tabs = {
    description = "Enable vertical tabs in Google Chrome profiles";
    wantedBy = [ "default.target" ];
    before = [ "graphical-session-pre.target" ];
    serviceConfig.Type = "oneshot";
    path = [ pkgs.jq ];
    script = ''
      chrome="''${XDG_CONFIG_HOME:-$HOME/.config}/google-chrome"
      [[ ! -L "$chrome/SingletonLock" ]] || exit 0

      for prefs in "$chrome"/{Default,Profile\ *}/Preferences; do
        [[ -f "$prefs" ]] || continue
        jq -e '.vertical_tabs.enabled == true' "$prefs" >/dev/null && continue
        tmp=$(mktemp "$prefs.XXXXXX")
        trap 'rm -f "$tmp"' EXIT
        jq -ce '.vertical_tabs.enabled = true' "$prefs" > "$tmp"
        mv "$tmp" "$prefs"
      done
    '';
  };
}
