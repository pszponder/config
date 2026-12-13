{ pkgs }:
pkgs.testers.runNixOSTest {
  name = "nixconfig-rootless";
  nodes.machine = {
    imports = [
      ../modules/podman.nix
      ../users/piotr.nix
    ];
    users.users.piotr.linger = true;
  };
  testScript = ''
    machine.wait_for_unit("multi-user.target")
    machine.succeed("test ! -S /run/podman/podman.sock && test ! -S /run/docker.sock")
    machine.succeed("grep ^piotr: /etc/subuid && grep ^piotr: /etc/subgid")
    machine.succeed("su - piotr -c 'podman info --format {{.Host.Security.Rootless}}' | grep -x true")
    machine.succeed("su - piotr -c 'podman compose version'")
  '';
}
