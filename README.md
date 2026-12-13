# nixconfig

The flake tracks nixos-unstable. Both UEFI hosts use systemd-boot, a 1 GiB FAT32 EFI partition at `/boot`, LUKS2 with ext4 at `/`, and zram swap. Hibernation is not configured.

| Host     | Desktop | Extras                        |
| -------- | ------- | ----------------------------- |
| kamigawa | GNOME   |                               |
| tpx1     | COSMIC  | Kanata and fingerprint reader |

## Test storage first

Run `devenv shell`, then `just test-disk` on x86_64 Linux with KVM. Disko installs a minimal system on a disposable virtual disk, boots it via UEFI, enters a VM-only passphrase, checks the mounts and zram, and switches generations. It uses the shared disk module and a shared Nix store. The test works before any host has generated files.

## Install from a minimal NixOS USB

**For a fresh installation only. The installer erases the entire selected disk.** Back up the machine first. Boot the x86_64 minimal NixOS ISO in UEFI mode. Connect to the internet (use `nmtui` for Wi-Fi) and run the following in the live environment.

```sh
curl -fsSL https://raw.githubusercontent.com/pszponder/nixconfig/main/install.sh | sudo bash
```

The one-liner runs the current installer as root and clones the public main branch. Prompts read from the terminal. To review the code first or install a specific revision, use a clean checkout instead.

```sh
sudo -i
git clone https://github.com/pszponder/nixconfig.git
cd nixconfig
less install.sh
bash install.sh
```

The tested minimal ISO includes Git. Neither method requires a Nix shell, devenv or Just.

1. Select the host and target disk. Match the model, size and serial number against `lsblk`. The installer lists writable, idle whole disks with stable IDs. For virtual disks, assign distinct serial numbers.
2. Wait for the host and Disko script to build. This uses the live Nix store, which is usually RAM-backed. If space runs out, the installer stops before formatting. A desktop build can need considerably more space than a minimal VM.
3. Check the summary. Type `ERASE` followed by a space and the exact ID shown. Anything else cancels. **After confirmation, changes cannot be rolled back.** If installation fails after formatting, inspect the error and mounts before retrying.
4. Enter and confirm a LUKS passphrase. Keep a secure recovery copy elsewhere. Set the separate login password for `piotr` when prompted. The installer leaves the root password unset. Use sudo for administration.
5. After the success message, run `poweroff`, remove the USB, then boot, unlock and sign in.

### After first boot

The installer uses a temporary clone to regenerate hardware and disk settings. It copies the selected branch and staged changes to `~/repos/github/pszponder/nixconfig`. The standard HTTPS GitHub origin is retained. Other remote URLs and local credentials are omitted. Review the generated files before committing.

```sh
cd ~/repos/github/pszponder/nixconfig
git diff --cached
findmnt -M /
findmnt -M /boot
sudo cryptsetup status "$(hostname)-crypt"
swapon --show
sudo nixos-rebuild test --flake .
```

### Repeat the installer test

Use a disposable UEFI VM with two blank virtual disks and the minimal ISO. Record both disks' SHA-256 checksums. Cancel at the erase prompt and check both hashes and the original checkout. Repeat with a confirmed target, power off and compare the second disk's hash again. Boot without the ISO and check login, mounts and the saved Git checkout. The automated `just test-disk` check covers storage separately.

## Development

Run `devenv shell` and `just` to list recipes. Use `just ok` to format, lint and evaluate the flake. Run `just test-disk` separately for the VM build. Use `just update` to refresh the lock file.

Build and activation recipes default to the local hostname. Pass a name to select another configuration. Activation always affects the local machine.

To add a host, create `hosts/NAME/default.nix` following an existing template. The installer discovers it automatically. The flake exposes the host once both generated files are visible to Git. To generate them separately without formatting, run `just bootstrap-hardware NAME /dev/disk/by-id/ID` on the target. Keep the original system.stateVersion for existing systems. The templates assume a fresh 26.11 installation.
