{ lib, pkgs, ... }: {
  # Both hosts share these features. Each host chooses its own desktop.
  imports = [
    ../modules/disk.nix
    ../modules/encrypted-login.nix
    ../modules/base.nix
    ../modules/packages.nix
    ../modules/maintenance.nix
    ../modules/desktop-packages.nix
    ../modules/webapps
    ../modules/docker.nix
    ../modules/printing
    ../users/piotr.nix
  ];

  boot = {
    loader.systemd-boot.enable = true;
    loader.efi.canTouchEfiVariables = true;
    kernelPackages = pkgs.linuxPackages_latest;
  };
  networking.networkmanager.enable = true;

  # A host can override this default with its local time zone.
  time.timeZone = lib.mkDefault "America/Denver";
  security.rtkit.enable = true;
  services = {
    pulseaudio.enable = false;
    pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
    };
  };
}
