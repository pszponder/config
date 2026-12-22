# Install NixOS remotely

Run these commands from `nixconfig/` on the controller, for example tpx1. The target can be an x86_64 UEFI workstation, VM or server. Start with [a host template](adding-a-host.md). A physical machine and a VM use the same commands.

**Installation erases the entire selected disk.** Verify backups and recovery console access first. For a running NixOS host that only needs configuration changes, use [maintenance](maintenance.md) or [signed updates](server-access.md#signed-updates).

## 1. Verify access and inspect

On the controller, start in the NixOS directory.

```sh
cd ~/repos/github/pszponder/config/nixconfig
```

- Install Nix with flakes, Just, Bash, OpenSSH, jq, GNU coreutils, tar, cpio and mkpasswd.
- Verify the SSH host fingerprint through the console or provider. Use key-based login and strict host verification. Keep private keys outside the repository.
- Use a private, user-owned tmpfs directory for `XDG_RUNTIME_DIR` (mode `0700`). Allow space for the kernel and initrd. Temporary build files are removed on exit. Session keys remain until reboot or manual cleanup.

Replace `192.0.2.10` with the target hostname, SSH alias or IPv4 address.

| Optional variable    | Purpose                                                         |
| -------------------- | --------------------------------------------------------------- |
| `REMOTE_PORT`        | Override TCP port 22                                            |
| `REMOTE_KNOWN_HOSTS` | Use a separate verified host file                               |
| `REMOTE_IDENTITY`    | Select a temporary client key. Use an agent for protected keys. |

```sh
just inspect-remote kamigawa piotr@192.0.2.10
```

Check architecture, firmware, memory, kexec status and disks. Record the drive’s serial number and unique whole-disk ID under `/dev/disk/by-id/`. Assign a serial to virtual disks if needed. Inspection makes no disk changes.

Kamigawa uses local LUKS unlock and automatic login. SSH stays disabled after installation unless you [enable it](server-access.md#administration-after-boot). Servers require a permanent administration key separate from temporary installer keys.

## 2. Reach the live installer

Choose one route.

### From Arch or another running Linux system

**This stops the running OS and interrupts services.** Before confirming the boot phrase, check the target has:

- UEFI, systemd, Bash, tar and kexec-tools.
- Root SSH or noninteractive sudo.
- Kernel support for kexec. Check Secure Boot and lockdown if blocked.
- Space under `/run` and enough RAM for the installer.
- Reachable wired DHCP. Static addresses, Wi-Fi and custom SSH ports may disappear after reboot.

```sh
just boot-remote kamigawa piotr@192.0.2.10
```

The controller builds the pinned netboot image, adds temporary credentials outside the Nix store and loads it via kexec. The installer listens on port 22. This step leaves the disk intact.

Wait for SSH to return. Keep the same target address and port mapping. The controller pins the new installer identity in `$XDG_RUNTIME_DIR/nixconfig-kamigawa/` and uses a temporary client key. Keep the controller session open until reboot. The original system's known-hosts entry remains intact.

### From a minimal NixOS ISO

Boot the x86_64 installer in UEFI mode. Connect to the network, authorize your public key for root and start sshd if needed.

On the ISO console, display the host fingerprint.

```sh
sudo ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub
```

Verify the fingerprint from the controller before connecting. Use a separate known-hosts file if reusing an address.

Skip `boot-remote`. For a local installation driven entirely at the console, use the [USB guide](install.md).

## 3. Prepare and review

```sh
just inspect-remote kamigawa root@192.0.2.10
```

Confirm the identity, disk model, size and serial again. If both host files already exist, skip generation and review them.

Otherwise substitute the whole-disk ID below. Preparation reads the live hardware and writes two files on the controller. It refuses to overwrite existing files.

```sh
just prepare-remote kamigawa root@192.0.2.10 /dev/disk/by-id/REPLACE_WITH_WHOLE_DISK_ID
```

Read both files before evaluating them. Hardware configuration is executable Nix code. Review network drivers for [SSH unlock](server-access.md#ssh-unlock) and verify the disk ID. Add only the intended files to Git so the flake sees them.

```sh
git add hosts/kamigawa/hardware-configuration.nix hosts/kamigawa/disk.nix
git diff --cached -- hosts/kamigawa
just validate
nix build --no-link .#install-kamigawa
```

The build is safe to run without connecting to the target. It builds the system, a checked Disko script and the pinned nixos-anywhere package. The package requires strict host verification throughout the installation.

## 4. Install and reboot

```sh
just install-remote kamigawa root@192.0.2.10
```

- Match the printed target, storage mode and disk. Enter the exact erase phrase to proceed. An empty or mismatched response cancels before formatting.
- For encrypted storage, save the disk passphrase and account password separately.
- For SSH unlock, record the initrd host fingerprint.

After a final disk check, nixos-anywhere formats the drive and installs the system. The controller provisions the account and removes the temporary disk key. The checkout and home files stay on the controller.

After success, detach any ISO or adjust the firmware boot order. Run the following command and confirm the reboot.

```sh
just reboot-remote kamigawa root@192.0.2.10
```

Reboot requires an installation completion marker. It clears the controller’s kexec session keys.

Unlock the disk and independently verify the installed SSH fingerprint before connecting. On workstations, [clone the checkout](../../README.md#get-the-repository) before following [first boot](first-boot.md).

## Recovery

- Before erasure, a normal reboot from the original disk can return to the previous OS. If kexec fails or the address changes, use the recovery console.
- After formatting starts, assume the old contents are gone. Check the live console, mounts and active encryption mappings. Boot a fresh installer before retrying. Never bypass a busy-disk or identity check.
- If a session is abandoned, retire its controller directory only after verifying that the temporary installer is no longer needed. The directory contains its private login key. A new boot refuses to replace an existing session.
