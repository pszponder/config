{
  programs.firefox = {
    enable = true;
    policies = {
      SearchEngines.Add = map (engine: {
        Name = engine.name;
        Alias = engine.shortcut;
        URLTemplate = builtins.replaceStrings [ "%s" ] [ "{searchTerms}" ] engine.url;
      }) (import ./search-engines.nix);

      # Map each Firefox add-on ID to its slug on addons.mozilla.org.
      ExtensionSettings =
        builtins.mapAttrs
          (_: slug: {
            installation_mode = "force_installed";
            install_url = "https://addons.mozilla.org/firefox/downloads/latest/${slug}/latest.xpi";
          })
          {
            "uBlock0@raymondhill.net" = "ublock-origin";
            "{446900e4-71c2-419f-a6a7-df9c091e268b}" = "bitwarden-password-manager";
            "{DDC359D1-844A-42a7-9AA1-88A850A938A8}" = "downthemall";
            "enhancerforyoutube@maximerf.addons.mozilla.org" = "enhancer-for-youtube";
            "extension@one-tab.com" = "onetab";
            "addon@darkreader.org" = "darkreader";
            "extension@tabliss.io" = "tabliss";
            "{d7742d87-e61d-4b78-b8a1-b469842139fa}" = "vimium-ff";
            "{d090b7ee-a385-4d54-b9a4-f7164d17756d}" = "catppuccin-mocha-mauve";
          };

      EnableTrackingProtection = {
        Value = true;
        Category = "strict";
        Locked = true;
      };
      HttpsOnlyMode = "force_enabled";
      DisableTelemetry = true;
      DisableFirefoxStudies = true;
      AutofillAddressEnabled = false;
      AutofillCreditCardEnabled = false;

      FirefoxHome = {
        SponsoredTopSites = false;
        SponsoredStories = false;
        Locked = true;
      };
      UserMessaging = {
        ExtensionRecommendations = false;
        FeatureRecommendations = false;
        UrlbarInterventions = false;
        MoreFromMozilla = false;
        Locked = true;
      };
    };
  };
}
