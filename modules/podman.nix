{ pkgs, ... }:
{
  virtualisation.podman.enable = true;
  # The module sets up Podman. Compose is a separate command-line tool.
  environment.systemPackages = [ pkgs.podman-compose ];

  # Keep the per-user socket only. The system API runs containers as root.
  systemd.sockets.podman.enable = false;
}
