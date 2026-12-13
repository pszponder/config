{ lib, pkgs, ... }:
{
  # The router reserves this address for the Brother HL-L2350DW.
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
  systemd.services.cups.preStart = lib.mkAfter ''
    install -m 0644 ${./printer.home.arpa.crt} /var/lib/cups/ssl/printer.home.arpa.crt
    install -Dm0444 ${./printer.home.arpa.crt} /tmp/.cups/ssl/printer.home.arpa.crt
  '';

  # Probe the printer separately so an offline printer cannot block CUPS.
  systemd.services.setup-brother-printer = {
    wantedBy = [ "multi-user.target" ];
    requires = [ "cups.service" ];
    wants = [ "network-online.target" ];
    after = [
      "cups.service"
      "network-online.target"
    ];
    path = [ pkgs.cups ];
    environment.LC_ALL = "C";
    serviceConfig = {
      Type = "oneshot";
      Restart = "on-failure";
      RestartSec = "1min";
    };
    script = ''
      printer=HL-L2350DW-2
      uri=ipps://printer.home.arpa:443/ipp/print
      if [ "$(lpstat -v "$printer")" != "device for $printer: $uri" ]; then
        lpadmin -p "$printer" -E -v "$uri" -m everywhere -D 'Brother HL-L2350DW'
      fi
      if [ "$(lpstat -d)" != "system default destination: $printer" ]; then
        lpadmin -d "$printer"
      fi
    '';
  };
}
