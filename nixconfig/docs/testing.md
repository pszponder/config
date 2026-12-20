# Test the configuration

From the installed checkout, enter the development shell.

```sh
cd ~/repos/github/pszponder/config
devenv shell
cd nixconfig
just
```

## Choose checks

| When | Check | What it establishes |
| --- | --- | --- |
| During an edit | `just check` | Evaluates flake outputs and security assertions. Incomplete hosts use placeholder hardware for these assertions. |
| Before applying changes | `just validate` | Adds formatting and lint checks. Use `just fmt` to rewrite formatting and review the diff. |
| After changing shared packages or modules | `just build NAME` for each ready host | Builds the complete system, including the selected desktop. |
| After storage changes | `just test-disk` on x86_64 Linux with KVM | Installs and boots a minimal VM, unlocks LUKS, checks mounts and zram, then switches configurations and checks persistence. |
| After remote deployment changes | `just test-remote` on x86_64 Linux with KVM | Installs over SSH, tests the selected boot mode and tests remote updates and rollback. |
| After installer changes | [ISO tests](#test-the-full-installer) | Exercises cancellation, disk selection and the saved checkout. |

The storage VM imports the shared disk module directly. It skips the interactive installer and desktop. Test those paths separately when they change.

## Security checks

`just validate` evaluates [security settings](../tests/security.nix) for every host. Missing hardware files are replaced with test settings for evaluation only. Checks cover LUKS2, sudo and firewall ports. Workstations default to disabled SSH and require matching firewall settings, local printing and rootless containers. A separate headless server fixture verifies key-only SSH without granting Piotr Nix daemon trust.

## Test the storage layout

```sh
uname -m
test -r /dev/kvm && test -w /dev/kvm && echo 'KVM accessible'
```

Expected output

```text
x86_64
KVM accessible
```

If both lines appear, run the [storage test](../tests/disk.nix).

```sh
just test-disk && echo 'Storage check passed'
```

Expect `Storage check passed` on success. Nix may reuse a cached result. Disko installs a minimal system on a disposable virtual disk, boots it via UEFI, enters a VM-only passphrase, checks the mounts and zram, and switches generations. It uses the shared disk module and a shared Nix store. The test works before any host has generated files.

## Test remote installation

Run `just test-remote` from `nixconfig/` on x86_64 Linux with KVM, QEMU, OpenSSH, `mkpasswd` and `nixos-rebuild`. Allow 6 GiB of guest RAM and space for a sparse 12 GiB disk under `/tmp`.

The [test runner](../tests/remote.sh) boots a minimal NixOS installer with a temporary SSH key and checks the virtual disk serial before running nixos-anywhere. The [VM configurations](../tests/remote.nix) use the locked Nixpkgs and install the server profile with the shared Disko layout. SSH listens through a loopback forward. The guest has no outbound internet access.

Run `just test-remote ssh` (the default) to verify that initrd SSH rejects the admin key and accepts the unlock key with a pinned host key, `just test-remote console` for serial LUKS unlock or `just test-remote plain` for unencrypted ext4. Each run starts from a blank virtual disk.

The test checks the account password through sudo, verifies storage, rejects an unsigned update and imports a signed closure with the [copy helper](../scripts/copy-signed.sh). A persistent file must survive both switch and rollback. Credentials, the signing cache and the virtual disk are temporary. The test skips kexec and does not change workstation SSH settings.

## Test the remote commands

Run `just test-deploy` on x86_64 Linux with KVM and at least 7 GiB of guest RAM. The [deployment test](../tests/deploy.sh) starts a Linux VM with kexec-tools, boots the pinned installer with a new SSH identity, prepares hardware files in a temporary checkout and tests overwrite refusal and cancellation. It then installs a server, reboots, unlocks LUKS and verifies SSH and sudo. The source guest runs NixOS. This test does not exercise a specific Arch kernel or physical firmware.

The [maintenance test](../tests/maintain.sh) runs in the same guest after installation. It rejects a mismatched hostname, compares generations, previews a signed update and tests it without changing the boot default. It then switches and rolls back with the signing key unavailable, verifying the running version, system profile and persistent file.

## Test the full installer

Run each combination from `nixconfig/` on x86_64 Linux with KVM, QEMU, OpenSSH, `mkfs.ext4`, `mkpasswd`, Git and Nix. Each run uses 8 GiB of guest memory, a sparse 32 GiB target and a 128 MiB control disk under `/tmp`. Allow additional space for the ISO and an uncompressed copy of the system closure for local tests.

```sh
just test-iso local server
just test-iso local workstation
just test-iso remote server
just test-iso remote workstation
```

The [runner](../tests/iso.sh) boots a [minimal UEFI ISO](../tests/iso.nix) with a temporary SSH key, serial console and read-only file share. The VM has no outbound network access. Both paths reject a mounted control disk, install to the target by stable ID and check the control disk checksum before booting without the ISO. After console unlock, the test checks LUKS2 and sudo. The [workstation fixture](../tests/iso-host.nix) tests automatic login, Umbriel and Noctalia with SSH enabled for inspection and large application bundles omitted. The server check expects no graphical login.

The [local test](../tests/iso-local.sh) drives the interactive installer from a clean checkout using a temporary signed cache. It cancels once, verifies the target is still blank and then installs. It checks that the source stays clean and the installed checkout has both generated files staged. The remote test runs `just prepare-remote` and `just install-remote` against the ISO. Run `just test-deploy` separately for the kexec path.

### Manual test with a stock ISO

Use a disposable UEFI VM with two blank virtual disks, distinct serial numbers and the minimal ISO. Keep physical drives disconnected from the VM. Follow the [installation guide](install.md) using the revision under test.

1. Before launching the installer, identify both whole disks with `lsblk -o NAME,MODEL,SERIAL,SIZE,MOUNTPOINTS`. In this example only, `vda` is the target and `vdb` is the control. Substitute your VM’s device names throughout.
2. Record hashes in the live environment. Reading two entire disks can take time.

   ```sh
   sudo sha256sum /dev/vda /dev/vdb > /tmp/before.sha256
   ```

3. Run the installer from a clean clone. Press Enter at the erase prompt. Expect `Cancelled. No disk changes.` Check both disks and the source checkout.

   ```sh
   sudo sha256sum -c /tmp/before.sha256
   git status --short
   ```

   Expect both checks to pass and no Git changes.

   ```text
   /dev/vda: OK
   /dev/vdb: OK
   ```

4. Run the installer again in the same live session. Confirm only the target. After success, check the control disk before powering off.

   ```sh
   grep ' /dev/vdb$' /tmp/before.sha256 | sudo sha256sum -c -
   ```

   Expect `/dev/vdb: OK`. Investigate any mismatch before using the installer on real hardware.

5. Power off, remove the ISO and boot the installed VM. Complete the [first boot checks](first-boot.md).
