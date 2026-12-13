{ pkgs, ... }:
{
  virtualisation.podman.enable = true;
  environment.systemPackages = [ pkgs.podman-compose ];

  # Keep the per-user socket only. The system API runs containers as root.
  systemd.sockets.podman.enable = false;
}
