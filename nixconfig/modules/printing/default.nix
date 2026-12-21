{ lib, pkgs, ... }:
{
  # The router reserves this address for the Brother HL-L2350DW.
  # This adds a local hostname mapping so the printer can be reached
  # by the name on its certificate without network discovery.
  networking.hosts."192.168.86.32" = [ "printer.home.arpa" ];
  services.avahi.enable = false;

  services.printing = {
    enable = true;
    browsed.enable = false;
    clientConf = ''
      TrustOnFirstUse No
      ValidateCerts Yes
    '';
  };

  # CUPS uses separate certificate stores for root and the unprivileged
  # IPPS backend. The latter has HOME=/tmp inside cups.service’s PrivateTmp.
  # mkAfter appends these commands to the existing CUPS startup steps.
  systemd.services.cups.preStart = lib.mkAfter ''
    install -m 0644 ${./printer.home.arpa.crt} /var/lib/cups/ssl/printer.home.arpa.crt
    install -Dm0444 ${./printer.home.arpa.crt} /tmp/.cups/ssl/printer.home.arpa.crt
  '';

  # Probe the printer separately so an offline printer cannot block CUPS.
  systemd.services.setup-brother-printer = {
    # Start at normal boot. requires pulls in CUPS and wants requests
    # network readiness. The after list controls their startup order.
    wantedBy = [ "multi-user.target" ];
    requires = [ "cups.service" ];
    wants = [ "network-online.target" ];
    after = [
      "cups.service"
      "network-online.target"
    ];
    # Put lpstat and lpadmin on the service PATH. The C locale makes
    # the text comparisons in the script independent of the desktop language.
    path = [ pkgs.cups ];
    environment.LC_ALL = "C";
    # Run the setup script once and retry 30 minutes later if it fails.
    serviceConfig = {
      Type = "oneshot";
      Restart = "on-failure";
      RestartSec = "30min";
    };
    script = ''
      # Only update the queue or default when CUPS reports a different value.
      main() {
        printer=HL-L2350DW-2
        uri=ipps://printer.home.arpa:443/ipp/print
        if [ "$(lpstat -v "$printer")" != "device for $printer: $uri" ]; then
          lpadmin -p "$printer" -E -v "$uri" -m everywhere -D 'Brother HL-L2350DW'
        fi
        if [ "$(lpstat -d)" != "system default destination: $printer" ]; then
          lpadmin -d "$printer"
        fi
      }

      main "$@"
    '';
  };
}
