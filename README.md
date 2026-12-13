# nixconfig

nixconfig manages two NixOS workstations using a single flake. Both share a common set of applications, services and encrypted storage settings. Each host selects its own desktop and hardware features through standard NixOS modules.

New to Nix? [Follow a workstation configuration from the flake to the desktop](docs/reading-nix.md). For repository layout, upgrades and recovery, see [Architecture and maintenance](docs/architecture.md).

## Install from a minimal NixOS USB

**The installer erases the entire selected disk.** Back up your data first. If NixOS is already installed, skip to [Updating an installed system](#updating-an-installed-system).

Both hosts use **LUKS2 encryption** for the root filesystem, including your home directory. The EFI partition stays unencrypted.

| Host     | Desktop | Extras                        |
| -------- | ------- | ----------------------------- |
| kamigawa | GNOME   |                               |
| tpx1     | COSMIC  | Kanata and fingerprint reader |

### 1. Boot the USB

Boot the x86_64 minimal NixOS ISO in UEFI mode. Connect to the internet with Ethernet or use `nmtui` for Wi-Fi. Identify your target disk before starting the installer.

```sh
lsblk -o NAME,MODEL,SERIAL,SIZE,FSTYPE,MOUNTPOINTS
```

### 2. Start the installer

Run this in the live terminal to execute [install.sh](install.sh) as root and clone the current `main` branch.

```sh
curl -fsSL https://raw.githubusercontent.com/pszponder/nixconfig/main/install.sh | sudo bash
```

To review the code first, use this alternative. The tested ISO includes Git. Neither method requires a Nix shell, devenv or Just.

```sh
sudo -i
git clone https://github.com/pszponder/nixconfig.git
cd nixconfig
less install.sh
bash install.sh
```

### 3. Choose the host and confirm the disk

1. **Select a host and disk.** Match the model, size and serial number with the `lsblk` output. The menu lists idle, writable disks with stable IDs.
2. **Wait for the build.** The installer builds the system and Disko script before formatting. The live Nix store usually runs in RAM. If it runs out of space, installation stops before erasing the disk.
3. **Review the summary.** Type `ERASE` followed by a space and the exact disk ID shown. Anything else cancels. After confirmation, formatting is irreversible. If a later step fails, inspect the error and mounts before retrying.
4. **Choose one strong passphrase and confirm it.** The installer uses it for LUKS and the initial password for `piotr`. Keep a recovery copy of the passphrase somewhere accessible without this machine. The root password stays unset. Use `sudo` for administration.
5. **Power off** after the success message with `sudo poweroff`. Remove the USB and start the machine.

## First boot

Enter the passphrase at the [Plymouth boot screen](modules/encrypted-login.nix). The NixOS logo and progress bar appear during startup. Once the disk is unlocked, GNOME or COSMIC starts automatically as `piotr`. Anyone who can unlock the disk can enter that session. A text console may show a plain passphrase prompt instead of the graphic.

Use the account password to unlock a locked screen and authenticate with `sudo`. A desktop keyring may still prompt separately because automatic login does not supply a password to the desktop.

### Changing passwords or disabling automatic login

LUKS and the account store independent credentials. A fresh install starts them with the same value. Running `passwd` changes only the account password. Changing the LUKS passphrase is a separate operation. A rebuild never synchronizes them or changes existing passwords.

To keep the graphical boot screen and require a desktop login, add `services.displayManager.autoLogin.enable = false;` to the host’s `default.nix` and rebuild.

### Verify encryption

Run these read-only checks on the installed machine.

```sh
lsblk -o NAME,TYPE,FSTYPE,MOUNTPOINTS
findmnt -no SOURCE,FSTYPE /
sudo cryptsetup status "$(hostname)-crypt"
swapon --show
```

Look for a `crypto_LUKS` partition containing `kamigawa-crypt` or `tpx1-crypt`. The mapping should be mounted at `/`, and `cryptsetup status` should report an active mapping of type `LUKS2`. If your mapping has a different name, use the name from `lsblk` in the status command.

The shared [Disko layout](modules/disk.nix) uses two GPT partitions.

| Location | Storage | Encrypted? |
| --- | --- | --- |
| `/boot` | 1 GiB FAT32 EFI partition for systemd-boot | No |
| `/` | Remaining disk space, formatted as ext4 inside LUKS2 | Yes |
| `/home` and `/nix` | Directories on the root filesystem | Yes |
| Swap | Compressed RAM on `/dev/zram0` | No disk swap or hibernation |

### Review the saved configuration

The installer saves the selected Git branch with the [generated host files](#adding-a-host) staged. Review them before committing. The standard HTTPS GitHub origin is retained. Other remote URLs and local credentials are omitted.

```sh
cd ~/repos/github/pszponder/nixconfig
git diff --cached
```

## Updating an installed system

For routine changes, use the installed checkout. Running `just switch` does not repartition or encrypt an existing disk.

```sh
cd ~/repos/github/pszponder/nixconfig
devenv shell
just
```

Edit the relevant [configuration files](#configuration-reference) and add any new files to Git so the flake can see them. Run `just validate` before applying changes.

| Command         | Effect                                                                   |
| --------------- | ------------------------------------------------------------------------ |
| `just validate` | Check formatting, lint and evaluate the flake without building the VM.   |
| `just diff`     | Build the host and compare its packages with the running system.         |
| `just preview`  | Show the activation plan without applying it.                            |
| `just test`     | Activate temporarily. The boot default stays unchanged.                  |
| `just switch`   | Activate and make the generation the boot default.                       |
| `just update`   | Refresh the locked inputs. Review the diff and rebuild to apply updates. |

Build and activation recipes default to the local hostname. Pass a name to select another configuration. Activation always affects the local machine.

Without Just, use `sudo nixos-rebuild test --flake .` to try a configuration temporarily.

### Keyboard remapping

Only `tpx1` imports [Kanata](modules/kanata/default.nix). To enable it on another host, add `../../modules/kanata` to that host’s imports and rebuild. Kanata auto-detects keyboards, so external keyboards can receive the same mappings. The [keymap](modules/kanata/kanata.kbd) assumes a US QWERTY layout.

Tap Caps Lock for Escape or hold it for Ctrl. Hold Space and press H, J, K or L to move left, down, up or right. With Kanata installed, check edits before rebuilding with `kanata --cfg modules/kanata/kanata.kbd --check`.

### Containers

Run `podman` and `podman compose` as your regular user. The system Podman socket is disabled. Check rootless mode with `podman info --format '{{.Host.Security.Rootless}}'` and expect `true`.

Before switching an existing Docker machine, back up any persistent data and plan to recreate containers. Podman uses separate storage. Docker commands, socket clients and Compose projects may need changes. Log out and back in after switching to refresh group membership.

### Security checks

`just validate` evaluates [security settings](tests/security.nix) for every host. Missing hardware files are replaced with test settings for evaluation only. Checks cover LUKS2, sudo, SSH, firewall ports, local printing and rootless container settings.

### Network printing

[Printing](modules/printing/default.nix) maps `printer.home.arpa` to the Brother HL-L2350DW’s reserved address, `192.168.86.32`. CUPS listens locally and prints over `ipps://printer.home.arpa:443/ipp/print`. Avahi and automatic printer discovery are disabled on both hosts.

The default queue is `HL-L2350DW-2`. The setup service retries every minute if the printer is unavailable during initial setup. Check the queue with `lpstat -t` and inspect setup errors with `journalctl -u setup-brother-printer`.

CUPS uses the [printer’s public certificate](modules/printing/printer.home.arpa.crt) and rejects unknown certificates. The current certificate expires on January 1, 2033. When renewing, verify the new SHA-256 fingerprint independently against the printer, replace the public certificate and rebuild both hosts. Never commit the private key. This trust configuration applies to CUPS only. Other IPPS printers will also need explicit trust.

## Configuration reference

Start with [kamigawa](hosts/kamigawa/default.nix) or [tpx1](hosts/tpx1/default.nix). Each host lists its imports explicitly. Follow an import to see where a setting comes from.

| To change… | Start here |
| --- | --- |
| Host discovery and package sources | [flake.nix](flake.nix) selects nixos-unstable. [flake.lock](flake.lock) pins the revisions. |
| Settings shared by both hosts | [workstation.nix](profiles/workstation.nix) selects the latest kernel package set, NetworkManager, PipeWire and the Denver time zone. |
| Boot disk and encryption | [disk.nix](modules/disk.nix) defines the layout. Each host’s generated `disk.nix` selects the physical drive. |
| User permissions | [piotr.nix](users/piotr.nix) grants access to sudo and NetworkManager. |
| Applications | [Command-line tools](modules/packages.nix), [desktop packages](modules/desktop-packages.nix) and [Chrome web apps](modules/webapps/default.nix) are shared. |
| Desktop and input | [GNOME](modules/gnome/default.nix), [COSMIC](modules/cosmic.nix), [Kanata mappings](modules/kanata/kanata.kbd) and [fingerprint service](modules/fingerprint.nix) are selected per host. |
| Background services | [Rootless Podman](modules/podman.nix), [printing](modules/printing/default.nix) and [weekly garbage collection](modules/maintenance.nix) apply to both hosts. |

### Adding a host

Create `hosts/NAME/default.nix` using an existing host as a template. Choose its desktop and optional features. The templates assume a fresh 26.11 installation. Keep the original `system.stateVersion` when adopting an existing system.

The installer discovers each `hosts/NAME/default.nix` template before the hardware is known. [bootstrap-hardware.sh](scripts/bootstrap-hardware.sh) generates two files beside it.

- `hardware-configuration.nix` describes detected hardware and drivers. It omits filesystem declarations because Disko supplies them.
- `disk.nix` stores the selected drive’s stable path under `/dev/disk/by-id/`. Review it when replacing a drive.

The flake exposes a host for builds once Git can see all three files. Until then, the template can appear in the installer even when `nix flake show` lists no corresponding system.

To generate both files separately without formatting, run `just bootstrap-hardware NAME /dev/disk/by-id/ID` on the target.

## Testing in a VM

### Test the storage layout

Run `devenv shell`, then `just test-disk` on x86_64 Linux with KVM. Disko installs a minimal system on a disposable virtual disk, boots it via UEFI, enters a VM-only passphrase, checks the mounts and zram, and switches generations. It uses the shared disk module and a shared Nix store. The test works before any host has generated files.

### Test the full installer

Use a disposable UEFI VM with two blank disks, distinct disk serial numbers and the minimal ISO.

1. Record both disks’ SHA-256 checksums.
2. Cancel at the erase prompt. Verify both hashes and the original checkout are unchanged.
3. Run the installer again and confirm one target. Power off and verify the second disk’s hash is unchanged.
4. Boot without the ISO. Follow the [first boot checks](#first-boot) to verify login, mounts, encryption and the saved checkout.
