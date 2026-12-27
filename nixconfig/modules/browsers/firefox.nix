{ lib, ... }:
{
  programs.firefox = {
    enable = true;

    # Betterfox 154, translated to editable NixOS defaults.
    # https://github.com/yokoffing/Betterfox/blob/067172a4b0dc90e78e5b8b94d9abfe6430c6a7be/user.js
    # Keep Firefox's OCSP, remote download checks, fullscreen warnings and
    # geolocation provider. Leave policy-managed settings to the block below.
    autoConfig = lib.concatStringsSep "\n" (
      lib.mapAttrsToList (name: value: "defaultPref(${builtins.toJSON name}, ${builtins.toJSON value});")
        {
          # Fastfox
          "gfx.content.skia-font-cache-size" = 20;
          "content.notify.interval" = 100000;
          "gfx.canvas.accelerated.cache-size" = 512;
          "image.mem.decode_bytes_at_a_time" = 32768;

          # Securefox
          "browser.download.start_downloads_in_tmp_dir" = true;
          "browser.uitour.enabled" = false;
          "privacy.globalprivacycontrol.enabled" = true;
          "privacy.antitracking.isolateContentScriptResources" = true;
          "security.csp.reporting.enabled" = false;
          "security.ssl.treat_unsafe_negotiation_as_broken" = true;
          "browser.xul.error_pages.expert_bad_cert" = true;
          "security.tls.enable_0rtt_data" = false;
          "browser.privatebrowsing.forceMediaMemoryCache" = true;
          "browser.sessionstore.interval" = 60000;
          "privacy.history.custom" = true;
          "network.http.speculative-parallel-limit" = 0;
          "network.dns.disablePrefetch" = true;
          "network.dns.disablePrefetchFromHTTPS" = true;
          "browser.urlbar.speculativeConnect.enabled" = false;
          "browser.places.speculativeConnect.enabled" = false;
          "network.prefetch-next" = false;
          "browser.urlbar.trimHttps" = true;
          "browser.urlbar.untrimOnUserInteraction.featureGate" = true;
          "browser.search.separatePrivateDefault.ui.enabled" = true;
          "browser.search.suggest.enabled" = false;
          "browser.urlbar.quicksuggest.enabled" = false;
          "browser.urlbar.groupLabels.enabled" = false;
          "browser.formfill.enable" = false;
          "network.IDN_show_punycode" = true;
          "dom.security.https_only_mode_error_page_user_suggestions" = true;
          "signon.formlessCapture.enabled" = false;
          "signon.privateBrowsingCapture.enabled" = false;
          "network.auth.subresource-http-auth-allow" = 1;
          "editor.truncate_user_pastes" = false;
          "extensions.enabledScopes" = 5;
          "network.http.referer.XOriginTrimmingPolicy" = 2;
          "pdfjs.enableScripting" = false;
          "permissions.default.desktop-notification" = 2;
          "permissions.default.geo" = 2;
          "browser.search.update" = false;
          "permissions.manager.defaultsUrl" = "";
          "extensions.getAddons.cache.enabled" = false;
          "datareporting.policy.dataSubmissionEnabled" = false;
          "toolkit.telemetry.unified" = false;
          "toolkit.telemetry.enabled" = false;
          "toolkit.telemetry.server" = "data:,";
          "toolkit.telemetry.archive.enabled" = false;
          "toolkit.telemetry.newProfilePing.enabled" = false;
          "toolkit.telemetry.shutdownPingSender.enabled" = false;
          "toolkit.telemetry.updatePing.enabled" = false;
          "toolkit.telemetry.bhrPing.enabled" = false;
          "toolkit.telemetry.firstShutdownPing.enabled" = false;
          "toolkit.telemetry.coverage.opt-out" = true;
          "toolkit.coverage.opt-out" = true;
          "toolkit.coverage.endpoint.base" = "";
          "browser.newtabpage.activity-stream.feeds.telemetry" = false;
          "browser.newtabpage.activity-stream.telemetry" = false;
          "datareporting.usage.uploadEnabled" = false;
          "app.normandy.enabled" = false;
          "app.normandy.api_url" = "";
          "nimbus.rollouts.enabled" = false;
          "breakpad.reportURL" = "";
          "browser.tabs.crashReporting.sendReport" = false;
          "browser.crashReports.unsubmittedCheck.enabled" = false;

          # Peskyfox
          # Firefox 162's vertical-tabs layout. Keep saved profile layouts editable.
          "browser.uiCustomization.state" = builtins.toJSON {
            currentVersion = 28;
            newElementCount = 1; # Reserve spring1.
            placements = {
              nav-bar = [
                "sidebar-button"
                "back-button"
                "forward-button"
                "stop-reload-button"
                "customizableui-special-spring1"
                "vertical-spacer"
                "alltabs-button"
                "urlbar-container"
                "privatebrowsing-button"
                "mini-window-button"
                "screenshot-button"
                "developer-button"
                "downloads-button"
                "reset-pbm-toolbar-button"
                "unified-extensions-button"
                "smartwindow-group-tabs-button"
                "ai-window-toggle"
                "addon_darkreader_org-browser-action"
                "_446900e4-71c2-419f-a6a7-df9c091e268b_-browser-action" # Bitwarden
              ];
              widget-overflow-fixed-list = [ "fxa-toolbar-menu-button" ];
              TabsToolbar = [ ];
              vertical-tabs = [ "tabbrowser-tabs" ];
            };
          };
          "extensions.getAddons.showPane" = false;
          "extensions.htmlaboutaddons.recommendations.enabled" = false;
          "browser.discovery.enabled" = false;
          "browser.shell.checkDefaultBrowser" = false;
          "browser.aboutConfig.showWarning" = false;
          "browser.startup.page" = 3;
          "browser.startup.homepage_override.mstone" = "ignore";
          "browser.aboutwelcome.enabled" = false;
          "browser.profiles.enabled" = true;
          "toolkit.legacyUserProfileCustomizations.stylesheets" = true;
          "browser.compactmode.show" = true;
          "browser.privateWindowSeparation.enabled" = false;
          "browser.ai.control.default" = "blocked";
          "browser.ml.enable" = false;
          "browser.ml.chat.enabled" = false;
          "browser.ml.chat.menu" = false;
          "browser.tabs.groups.smart.enabled" = false;
          "browser.ml.linkPreview.enabled" = false;
          "full-screen-api.transition-duration.enter" = "0 0";
          "full-screen-api.transition-duration.leave" = "0 0";
          "browser.urlbar.trending.featureGate" = false;
          "browser.newtabpage.activity-stream.default.sites" = "";
          "browser.newtabpage.activity-stream.feeds.section.topstories" = false;
          "browser.newtabpage.activity-stream.showSponsoredCheckboxes" = false;
          "browser.download.manager.addToRecentDocs" = false;
          "browser.download.open_pdf_attachments_inline" = true;
          "browser.bookmarks.openInTabClosesMenu" = false;
          "findbar.highlightAll" = true;

          # Leave Ctrl+. available for shortcuts in web editors.
          "widget.gtk.native-emoji-dialog" = false;
        }
    );

    policies = {
      # Apply to existing profiles that already have a sidebar layout saved.
      Preferences =
        lib.mapAttrs
          (_: value: {
            Value = value;
            Status = "user";
          })
          {
            "sidebar.revamp" = true;
            "sidebar.verticalTabs" = true;
            "sidebar.visibility" = "expand-on-hover";
          };

      SearchEngines.Add = map (engine: {
        Name = engine.name;
        Alias = engine.shortcut;
        URLTemplate = engine.url;
      }) (import ./search-engines.nix);

      # uBO replaces the selected lists at startup, so include its defaults.
      "3rdparty".Extensions."uBlock0@raymondhill.net".toOverwrite.filterLists = [
        "user-filters"
        "ublock-filters"
        "ublock-badware"
        "ublock-privacy"
        "ublock-unbreak"
        "ublock-quick-fixes"
        "easylist"
        "easyprivacy"
        "urlhaus-1"
        "plowe-0"

        # https://github.com/yokoffing/filterlists#enhanced
        "adguard-spyware-url"
        "fanboy-cookiemonster"
        "ublock-cookies-easylist"
        "ublock-annoyances"
        "https://raw.githubusercontent.com/yokoffing/filterlists/main/click2load.txt"
        "https://raw.githubusercontent.com/DandelionSprout/adfilt/master/LegitimateURLShortener.txt"
      ];

      # Map each Firefox add-on ID to its slug on addons.mozilla.org.
      ExtensionSettings =
        builtins.mapAttrs
          (_: slug: {
            installation_mode = "force_installed";
            install_url = "https://addons.mozilla.org/firefox/downloads/latest/${slug}/latest.xpi";
            default_area =
              if
                builtins.elem slug [
                  "bitwarden-password-manager"
                  "darkreader"
                ]
              then
                "navbar"
              else
                "menupanel";
          })
          {
            "uBlock0@raymondhill.net" = "ublock-origin";
            "{446900e4-71c2-419f-a6a7-df9c091e268b}" = "bitwarden-password-manager";
            "{DDC359D1-844A-42a7-9AA1-88A850A938A8}" = "downthemall";
            "enhancerforyoutube@maximerf.addons.mozilla.org" = "enhancer-for-youtube";
            "extension@one-tab.com" = "onetab";
            "addon@darkreader.org" = "darkreader";
            "{d7742d87-e61d-4b78-b8a1-b469842139fa}" = "vimium-ff";
            # Recoloured by the dotfiles' theme command (theme-policy.nix).
            "pywalfox@frewacom.org" = "pywalfox";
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
        TopSites = false;
        Widgets.Enabled = false;
        Weather = false;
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
