# Install NixOS remotely

Run these commands from `nixconfig/` on the controller, for example tpx1. The target can be an x86_64 UEFI workstation, VM or server. Start with [a host template](adding-a-host.md). A physical machine and a VM use the same commands.

**Installation erases the entire selected disk.** Verify backups and recovery console access first. For a running NixOS host that only needs configuration changes, use [maintenance](maintenance.md) or [signed updates](server-access.md#signed-updates).

## 1. Verify access and inspect

Use a trusted controller with Nix flakes, Just, Bash, OpenSSH, jq, GNU coreutils, tar, cpio and mkpasswd. Keep private keys outside the repository. Confirm the SSH host fingerprint using the target console or provider before accepting it in your SSH client. The commands require key-based login and strict host verification.

The controller needs a private, user-owned `XDG_RUNTIME_DIR` on tmpfs (mode `0700`). Keep enough free space for the kernel and initrd during kexec. The installer checks available space before boot confirmation and removes its temporary workspace on exit. Session keys remain until reboot or manual cleanup.

The following example uses a fictional address. Replace it with Kamigawa's address. Use a hostname, SSH alias or IPv4 address. Connections default to TCP 22. Set `REMOTE_PORT` for another port, `REMOTE_KNOWN_HOSTS` for a separate verified host file, or `REMOTE_IDENTITY` for a dedicated unencrypted temporary client key. For passphrase-protected keys, use your SSH agent.

```sh
just inspect-remote kamigawa piotr@192.0.2.10
```

Inspect reports the OS, architecture, firmware mode, memory, kexec status and block devices. It does not reboot, partition or write hardware files. Record the physical drive's serial number and stable whole-disk ID. The machine must expose a unique `/dev/disk/by-id/` link. Assign a serial to a virtual disk if needed.

Kamigawa currently uses local LUKS unlock and automatic desktop login. SSH stays disabled on the installed workstation unless you [opt in before building](server-access.md#administration-after-boot). A server needs a permanent administration public key in its host configuration. Temporary installer keys are separate.

## 2. Reach the live installer

Choose one route.

### From Arch or another running Linux system

The target needs systemd, Bash, tar, kexec-tools, UEFI, a kernel that allows kexec, and root SSH or noninteractive sudo. Check Secure Boot and kernel lockdown if loading a kernel is prohibited. Allow space for the installer in the target's `/run` and enough free RAM to load it. Use wired DHCP and make sure the address will remain reachable. A static network, Wi-Fi or a custom SSH daemon port may disappear at reboot.

```sh
just boot-remote kamigawa piotr@192.0.2.10
```

**This stops the current OS and interrupts services.** Confirm the exact boot phrase only when ready. The controller builds the pinned NixOS netboot image, appends temporary SSH credentials outside the Nix store and loads it using the running system's kexec-tools. The installer listens on port 22. This step does not run Disko.

Wait for SSH to return. Keep the same target address and port mapping. The controller pins the new installer identity in `$XDG_RUNTIME_DIR/nixconfig-kamigawa/` and uses a temporary client key. Keep the controller session open until reboot. The original system's known-hosts entry remains intact.

### From a minimal NixOS ISO

Boot the x86_64 minimal NixOS installer in UEFI mode and establish networking. From its console, authorize your administration public key for root and start sshd if needed. Check the host fingerprint with `sudo ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub`. Verify that fingerprint on the controller when connecting to the installer for the first time. A separate known-hosts file is useful when reusing an existing machine's address.

Skip `boot-remote`. For a local installation driven entirely at the console, use the [USB guide](install.md).

## 3. Prepare and review

```sh
just inspect-remote kamigawa root@192.0.2.10
just prepare-remote kamigawa root@192.0.2.10 /dev/disk/by-id/REPLACE_WITH_WHOLE_DISK_ID
```

Match the target identity, model, size and serial again. Preparation runs `nixos-generate-config --show-hardware-config --no-filesystems` on the live machine. It writes only the two generated files in the controller's host directory and refuses to replace existing files. If the host already has both files, review them and skip generation. Keep the files from the same machine together.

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

Review the printed target, storage mode and disk. Enter the exact erase phrase to continue. An empty or mismatched confirmation cancels before formatting. Encrypted installations prompt separately for the disk passphrase and account password. Keep both safe. SSH unlock also prints an initrd host fingerprint to record securely.

The installer checks the drive again immediately before formatting. nixos-anywhere runs the Disko and installation phases. The controller provisions the account through the mounted system and removes the temporary disk key. This workflow leaves the checkout on the controller. It does not copy your dotfiles, GitHub keys or home directory.

After success, detach any ISO or adjust the firmware boot order. Run the following command and confirm the reboot.

```sh
just reboot-remote kamigawa root@192.0.2.10
```

The command requires a completion marker for the selected host on that live system. It removes the controller's kexec session keys after requesting reboot. Unlock the disk using the configured method. Verify the installed SSH fingerprint independently before connecting if SSH is enabled. For workstations, follow the [first boot guide](first-boot.md) after cloning your repository.

## Recovery

- Before erasure, a normal reboot from the original disk can return to the previous OS. If kexec fails or the address changes, use the recovery console.
- After formatting starts, assume the old contents are gone. Check the live console, mounts and active encryption mappings. Boot a fresh installer before retrying. Never bypass a busy-disk or identity check.
- If a session is abandoned, retire its controller directory only after verifying that the temporary installer is no longer needed. The directory contains its private login key. A new boot refuses to replace an existing session.
