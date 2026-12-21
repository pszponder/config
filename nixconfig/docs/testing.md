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

The [security assertions](../tests/security.nix) run during `just validate`. Incomplete hosts use test hardware.

- All hosts — storage layout, sudo and firewall ports.
- Workstations — SSH policy, local printing and rootless containers.
- Server fixtures — key-only SSH without Nix daemon trust for Piotr.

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

Nix may reuse a cached result. The VM tests UEFI boot, LUKS unlock, mounts, zram and persistence after switching generations. It uses a disposable disk and shared Nix store. No host hardware files are required.

## Test remote installation

Requires x86_64 Linux, KVM, QEMU, OpenSSH, mkpasswd and nixos-rebuild. Allow 6 GiB of guest RAM and a sparse 12 GiB disk under `/tmp`.

Each command starts with a blank virtual disk. Choose the mode you changed.

```sh
just test-remote ssh      # Default. Reject the admin key and verify the unlock key.
just test-remote console  # Unlock LUKS over the serial console.
just test-remote plain    # Boot unencrypted ext4.
```

The [runner](../tests/remote.sh) checks the disk serial before installing the [server fixture](../tests/remote.nix). SSH uses loopback. The guest has no outbound network access.

Expect sudo and storage checks, rejection of unsigned updates, [signed transfer](../scripts/copy-signed.sh) and persistence across switch and rollback. This test skips kexec.

## Test the remote commands

Requires x86_64 Linux, KVM and 7 GiB of guest RAM.

```sh
just test-deploy
```

1. The [deployment test](../tests/deploy.sh) starts a NixOS VM and boots the installer with kexec. It verifies overwrite refusal and cancellation, installs a server, reboots and checks LUKS, SSH and sudo.
2. The [maintenance test](../tests/maintain.sh) rejects a mismatched hostname, previews a signed update and verifies temporary activation. It switches and rolls back without the signing key, checking persistent data.

Physical firmware and other distributions’ kernels require separate testing.

## Test the full installer

Run each combination from `nixconfig/` on x86_64 Linux with KVM, QEMU, OpenSSH, `mkfs.ext4`, `mkpasswd`, Git and Nix. Each run uses 8 GiB of guest memory, a sparse 32 GiB target and a 128 MiB control disk under `/tmp`. Allow additional space for the ISO and an uncompressed copy of the system closure for local tests.

```sh
just test-iso local server
just test-iso local workstation
just test-iso remote server
just test-iso remote workstation
```

The [runner](../tests/iso.sh) boots a [UEFI ISO](../tests/iso.nix) with a read-only share and no outbound network. Both paths reject a mounted control disk, verify its checksum and boot the target without the ISO.

| Scenario | Expected behavior |
| --- | --- |
| [Local](../tests/iso-local.sh) | A cancelled run leaves the disk blank. Installation uses a signed cache. The source stays clean and the installed checkout has both generated files staged. |
| Remote | The controller prepares and installs against the ISO. Test kexec separately with `just test-deploy`. |
| [Workstation](../tests/iso-host.nix) | Automatic login, Umbriel and Noctalia. SSH is enabled for inspection. Large application bundles are omitted. |
| Server | No graphical login. |

Both roles check LUKS2 and sudo after console unlock.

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
