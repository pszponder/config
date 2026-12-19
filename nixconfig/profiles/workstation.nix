# NixOS calls this module with a set of arguments. We use lib for helper
# functions and pkgs for packages. The ... accepts the remaining arguments.
{ lib, pkgs, ... }: {
  # Both hosts share these features. Each host chooses its own desktop.
  # Paths are relative to this file. Importing a directory loads default.nix.
  imports = [
    ../modules/disk.nix
    ../modules/encrypted-login.nix
    ../modules/base.nix
    ../modules/packages.nix
    ../modules/maintenance.nix
    ../modules/desktop-packages.nix
    ../modules/browsers
    ../modules/webapps
    ../modules/podman.nix
    ../modules/virtualisation.nix
    ../modules/printing
    ../users/piotr.nix
  ];

  boot = {
    loader.systemd-boot.enable = true;
    loader.efi.canTouchEfiVariables = true;
    # The latest kernel package set comes from the revision in flake.lock.
    kernelPackages = pkgs.linuxPackages_latest;
  };
  networking.networkmanager.enable = true;

  # A host can override this default with its local time zone.
  time.timeZone = lib.mkDefault "America/Denver";
  # RTKit lets audio processes request real-time scheduling.
  security.rtkit.enable = true;
  services = {
    pulseaudio.enable = false;
    # PipeWire handles sound for both ALSA and PulseAudio clients.
    # support32Bit also covers 32-bit ALSA applications.
    pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
    };
  };
}
