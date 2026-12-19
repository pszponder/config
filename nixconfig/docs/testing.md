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
| After installer changes | [Two-disk VM procedure](#test-the-full-installer) | Exercises cancellation, disk selection and the saved checkout. |

The storage VM imports the shared disk module directly. It skips the interactive installer and desktop. Test those paths separately when they change.

## Security checks

`just validate` evaluates [security settings](../tests/security.nix) for every host. Missing hardware files are replaced with test settings for evaluation only. Checks cover LUKS2, sudo, SSH, firewall ports, local printing and rootless container settings.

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

## Test the full installer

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
