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
      "hipekcciheckooncpjeljhnekcoolahp" # Tabliss
      "dbepggeogbaibhgnhhndojpepiihcmeb" # Vimium
    ];
    policies.SiteSearchSettings = import ./search-engines.nix;
  };
}
