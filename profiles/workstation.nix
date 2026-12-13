{ lib, pkgs, ... }: {
  imports = [
    ../modules/disk.nix
    ../modules/base.nix
    ../modules/packages.nix
    ../modules/maintenance.nix
    ../modules/desktop-packages.nix
    ../modules/webapps
    ../modules/docker.nix
    ../modules/printing.nix
    ../users/piotr.nix
  ];

  boot = {
    loader.systemd-boot.enable = true;
    loader.efi.canTouchEfiVariables = true;
    kernelPackages = pkgs.linuxPackages_latest;
  };
  networking.networkmanager.enable = true;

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
