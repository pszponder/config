# NixOS workstations

The flake tracks nixos-unstable. Both UEFI hosts use systemd-boot, a 1 GiB FAT32 EFI partition at `/boot`, LUKS2 with ext4 at `/`, and zram swap. Hibernation is not configured.

| Host     | Desktop | Extras                        |
| -------- | ------- | ----------------------------- |
| kamigawa | GNOME   |                               |
| tpx1     | COSMIC  | Kanata and fingerprint reader |

## Test storage first

Run `devenv shell`, then `just test-disk` on x86_64 Linux with KVM. Disko installs a minimal system on a disposable virtual disk, boots it via UEFI, enters a VM-only passphrase, checks the mounts and zram, and switches generations. It uses the shared disk module and a shared Nix store. The test works before any host has generated files.

## Fresh installation from a minimal NixOS ISO

Use a blank disk in a disposable UEFI VM first. Give the virtual disk a serial number so it appears under `/dev/disk/by-id`. The steps below assume a network connection and a checkout of this repository in the live system. Existing installations need a separate migration plan.

### Identify the disk and generate configuration

In the live system, enter a root shell and change into the checkout. Replace the example ID with the whole disk's stable ID. Never select the installer USB or a partition.

```sh
sudo -i
cd /path/to/newnix
export NIX_CONFIG="experimental-features = nix-command flakes"
host=kamigawa
test -d /sys/firmware/efi || exit 1
lsblk -o NAME,MODEL,SERIAL,SIZE,TYPE,FSTYPE,MOUNTPOINTS
ls -l /dev/disk/by-id/
disk=/dev/disk/by-id/virtio-PhaseOne
bash scripts/bootstrap-hardware.sh "$host" "$disk"
cat hosts/"$host"/{hardware-configuration,disk}.nix
git add hosts/"$host"/{hardware-configuration,disk}.nix
```

The script only generates files. It refuses to replace existing ones. If both already exist, review them against the target hardware instead. With Just available, the equivalent is `just bootstrap-hardware "$host" "$disk"`. Only hosts with both files visible to Git appear in the flake.

### Build and verify the target

```sh
config=".#nixosConfigurations.$host.config"
nix build --no-link "$config.system.build.toplevel" || exit 1
target=$(nix eval --raw "$config.disko.devices.disk.main.device")
test "$target" = "$disk" || exit 1
lsblk -o NAME,MODEL,SERIAL,SIZE,TYPE,FSTYPE,MOUNTPOINTS "$target"
```

**Stop unless the selected disk is disposable or backed up. The Disko script erases the entire configured disk.** Enter the encryption passphrase interactively and keep a recovery copy somewhere safe.

```sh
script=$(nix build --no-link --print-out-paths "$config.system.build.diskoScript") || exit 1
read -r -p "Type the full disk ID path to erase $target: " confirm
test "$confirm" = "$target" || exit 1
"$script" || exit 1
findmnt -R /mnt
```

Confirm that `/mnt` is ext4 on the encrypted mapper and `/mnt/boot` is vfat before continuing.

```sh
nixos-install --flake ".#$host"
nixos-enter --root /mnt --command 'passwd piotr'
```

Save the two generated files with the checkout before shutting down. For a clean checkout on the live system, copy the tracked files to the installed user's home.

```sh
mkdir -p /mnt/home/piotr/newnix
git ls-files -z | tar --null -T - -cf - | tar -xf - -C /mnt/home/piotr/newnix
nixos-enter --root /mnt --command 'chown -R piotr:users /home/piotr/newnix'
poweroff
```

### Verify after removing the ISO

Unlock the disk, sign in as piotr and verify storage. The copied checkout contains no Git history. Keep the generated files when restoring your Git checkout.

```sh
cd ~/newnix
findmnt -M /
findmnt -M /boot
sudo cryptsetup status "$(hostname)-crypt"
swapon --show
sudo nixos-rebuild test --flake "path:$PWD#$(hostname)"
```

## Development

Run `devenv shell` and `just` to list recipes. Use `just ok` to format, lint and evaluate the flake. Run `just test-disk` separately for the VM build. Use `just update` to refresh the lock file.

Build and activation recipes default to the local hostname. Pass a name to select another configuration. Activation always affects the local machine.

To add a host, copy a host's default.nix, register its name in flake.nix and generate both machine-specific files. Keep the original system.stateVersion for existing systems. The templates assume a fresh 26.11 installation.
