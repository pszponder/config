# NixOS configuration

One flake manages [tpx1](hosts/tpx1/default.nix) and [kamigawa](hosts/kamigawa/default.nix). Both use Umbriel and Noctalia. Each host needs its own hardware and disk files.

From the repository root, run `just nix hosts` to distinguish configured systems from [templates awaiting hardware files](docs/adding-a-host.md). Run `just nix` for the full command list.

## Fresh installation

**The installer erases the entire selected disk.** Back up your data and verify the drive’s serial number before confirming.

1. For a new machine, [add a host](docs/adding-a-host.md). For a server, [choose storage and SSH access](docs/server-access.md).
2. Follow the [USB installation guide](docs/install.md) or [remote installation guide](docs/install-remote.md).
3. Complete the [first boot checks](docs/first-boot.md) and set up dotfiles.

On these workstations, anyone who unlocks the encrypted disk enters the desktop as `piotr`.

## Updating an installed system

Use the existing checkout on the machine you want to change. Enter the [development shell](../docs/development.md) for the validation tools.

```sh
cd ~/repos/github/pszponder/config
devenv shell
just nix validate
just nix preview
```

The preview may ask for sudo. It leaves the running system unchanged. After review, `just nix switch` asks for confirmation before activating the configuration and making it the boot default.

## Inspect and recover

Run `just nix status` on the installed host to compare the active and booted systems, check the persistent profile and see failed services. Review `just nix history` before choosing a recovery action.

- After a temporary `just nix test`, reboot to return to the boot default.
- After a persistent switch, `just nix rollback` asks for confirmation before activating the previous profile generation and making it the boot default. Application data and checkout files stay in place.

See [maintenance and recovery](docs/maintenance.md) for remote updates and recovery from an unbootable system.

## Guides

- [Reading Nix](docs/reading-nix.md) · [Where to make changes](docs/architecture.md#where-do-i-make-this-change)
- [Testing](docs/testing.md) · [Keyboard remapping](docs/kanata.md) · [Printing](modules/printing/README.md)
