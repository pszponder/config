# NixOS workstations

The flake tracks nixos-unstable. Each host imports its generated hardware settings, the shared workstation profile and selected NixOS modules.

| Host     | Desktop | Extras                        |
| -------- | ------- | ----------------------------- |
| kamigawa | GNOME   |                               |
| tpx1     | COSMIC  | Kanata and fingerprint reader |

## Set up a host

Install NixOS normally. The workstation profile assumes UEFI and systemd-boot. Create the piotr account during installation and set its password. This repository does not provision disks or manage passwords.

On the installed system, enter the development shell and generate hardware settings locally. Substitute the target hostname in these examples.

```sh
devenv shell
just bootstrap-hardware kamigawa
git add hosts/kamigawa/hardware-configuration.nix
just validate
just build kamigawa
just diff kamigawa
just preview kamigawa
just test kamigawa
just switch kamigawa
```

You can also copy the installed system's /etc/nixos/hardware-configuration.nix into the host directory. Review mounts, swap, encryption and boot settings against the installed configuration before activation. Keep the original system.stateVersion for existing systems. The templates assume a fresh 26.11 installation.

Only hosts with a hardware file visible to Git appear in nixosConfigurations. Before adding one, flake checks cover no host systems. Regenerate hardware settings after repartitioning. Never generate them on a different machine for the target.

## Development

Run `devenv shell` and `just` to list recipes. Use `just ok` to format and validate. Use `just update` to refresh the system flake lock.

Build and activation recipes default to the local hostname. Pass a name to select another configuration. For example, use `just build kamigawa` from bitrealm. Activation always affects the local machine.

To add a host, create hosts/NAME/default.nix, register NAME in flake.nix and add its generated file. Import reusable features from modules/ and keep machine-specific overrides in the host directory. Add new files to Git before evaluating the flake.
