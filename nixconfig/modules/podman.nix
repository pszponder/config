{ pkgs, ... }:
{
  virtualisation.podman.enable = true;
  # Distrobox uses rootless Podman for persistent Linux shells.
  environment.systemPackages = [
    pkgs.distrobox
    pkgs.podman-compose
  ];

  # Keep the per-user socket only. The system API runs containers as root.
  systemd.sockets.podman.enable = false;
}
