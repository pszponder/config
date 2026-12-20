# nixconfig

nixconfig manages two NixOS workstations using a single flake. Both share a common set of applications, services and encrypted storage settings. Each host selects its own desktop and hardware features through standard NixOS modules.

Both hosts run Umbriel with Noctalia Shell. [kamigawa](hosts/kamigawa/default.nix) uses the standard workstation profile. [tpx1](hosts/tpx1/default.nix) also enables Kanata keyboard remapping and fingerprint support.

## Install from a minimal NixOS USB

Follow the [minimal USB installation guide](docs/install.md) to connect to the network, identify the target drive, run the installer and boot the encrypted system.

**A fresh install erases the entire selected disk.** Back up your data first. For an existing installation, see [Updating an installed system](#updating-an-installed-system).

## Install remotely

Follow the [remote installation guide](docs/install-remote.md) to inspect a Linux machine, boot a temporary installer or use a minimal ISO, and install with nixos-anywhere. The controller builds the selected host before disk erasure.

## First boot

Enter the LUKS passphrase to unlock the disk. **Anyone who unlocks it enters the desktop automatically as `piotr`.** Follow the [first boot guide](docs/first-boot.md) to verify encryption, review the saved configuration and change login settings.

## Updating an installed system

For routine changes, use the installed checkout. Running `just switch` does not repartition or encrypt an existing disk.

```sh
cd ~/repos/github/pszponder/config
devenv shell
cd nixconfig
just
```

Once your GitHub SSH key is configured, run `just remote-ssh` from the repository root to switch this checkout’s `origin` from HTTPS to SSH.

Edit the relevant [configuration files](#configuration-reference) and add any new files to Git so the flake can see them. Run `just validate` before applying changes.

| Command         | Effect                                                                   |
| --------------- | ------------------------------------------------------------------------ |
| `just validate` | Check formatting, lint and evaluate the flake without building the VM.   |
| `just diff`     | Build the host and compare its packages with the running system.         |
| `just preview`  | Show the activation plan without applying it.                            |
| `just test`     | Activate temporarily. The boot default stays unchanged.                  |
| `just switch`   | Activate and make the generation the boot default.                       |
| `just update`   | Refresh the locked inputs. Review the diff and rebuild to apply updates. |
| `just upgrade`  | Refresh the locked inputs, then prompt to activate as the boot default.  |

The commands above activate on the local machine, even when you pass another hostname. To manage a remote NixOS system over SSH, follow [remote maintenance](docs/maintenance.md#update-a-remote-machine). Start with `just diff-remote HOST`.

See [maintenance and recovery](docs/maintenance.md) for the full update and rollback procedure.

### Containers

Run `podman` and `podman compose` as your regular user. The system Podman socket is disabled. Check rootless mode with `podman info --format '{{.Host.Security.Rootless}}'` and expect `true`.

Before switching an existing Docker machine, back up any persistent data and plan to recreate containers. Podman uses separate storage. Docker commands, socket clients and Compose projects may need changes. Log out and back in after switching to refresh group membership.

## Configuration reference

Start with [kamigawa](hosts/kamigawa/default.nix) or [tpx1](hosts/tpx1/default.nix). Each host lists its imports explicitly. Follow an import to see where a setting comes from.

| To change… | Start here |
| --- | --- |
| Host discovery and package sources | [flake.nix](flake.nix) selects nixos-unstable. [flake.lock](flake.lock) pins the revisions. |
| Shared configuration | [common.nix](profiles/common.nix) defines shared boot, storage and account settings. [server.nix](profiles/server.nix) adds headless administration with SSH keys. |
| Settings shared by both workstations | [workstation.nix](profiles/workstation.nix) selects the latest kernel package set, NetworkManager, PipeWire and the Denver time zone. |
| Boot disk and encryption | [disk.nix](modules/disk.nix) defines the layout. Each host’s generated `disk.nix` selects the physical drive. |
| User permissions | [piotr.nix](users/piotr.nix) grants access to sudo and NetworkManager. |
| Applications | [Command-line tools](modules/packages.nix), [desktop packages](modules/desktop-packages.nix), [browser policies](modules/browsers) and [Chrome web apps](modules/webapps/default.nix) are shared. |
| Desktop and input | [Noctalia](modules/noctalia/default.nix), [Kanata keyboard guide](docs/kanata.md) and [fingerprint service](modules/fingerprint.nix) are selected per host. |
| Background services | [Rootless Podman](modules/podman.nix), [printing](modules/printing/default.nix) and [weekly garbage collection](modules/maintenance.nix) apply to both hosts. |

## Documentation

| Guide | Use it to |
| --- | --- |
| [USB installation](docs/install.md) | Install from a minimal NixOS USB. |
| [Server storage and access](docs/server-access.md) | Choose console or SSH unlock, configure key-only administration and sign updates. |
| [First boot](docs/first-boot.md) | Check storage, passwords and the saved checkout. |
| [Maintenance and recovery](docs/maintenance.md) | Update dependencies, rebuild and roll back. |
| [Reading Nix](docs/reading-nix.md) | Follow a configuration from the flake to the desktop. |
| [Architecture](docs/architecture.md) | Understand module imports and extend the configuration. |
| [Adding a host](docs/adding-a-host.md) | Create a template and generate hardware files. |
| [Testing](docs/testing.md) | Validate security settings and test installation in a VM. |
| [Network printing](modules/printing/README.md) | Check the Brother queue, troubleshoot setup and renew the certificate. |
| [Kanata](docs/kanata.md) | Configure keyboard remapping. |
