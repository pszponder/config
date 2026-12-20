# Install from a minimal NixOS USB

Use this guide for a fresh installation of `kamigawa` or `tpx1` from a bootable [x86_64 minimal NixOS USB](https://nixos.org/download/). For routine changes, follow [Updating an installed system](maintenance.md).

**The installer erases every partition on the selected drive.** Verify your backup and disconnect any drives you want to protect before booting. Keep the installer USB connected until shutdown.

For servers, first select a [storage mode and SSH keys](server-access.md). The following instructions describe workstation defaults. Plain mode uses the password for the account alone. For SSH unlock, record the initrd host fingerprint printed during installation. Servers boot to a console without automatic desktop login.

The [installer](../install.sh) creates an unencrypted EFI partition and a LUKS2-encrypted root filesystem containing your home directory. It handles partitioning, mounting, hardware detection and `nixos-install`. Skip the manual partitioning steps in the NixOS manual.

The examples below show selected lines from a fictional installation. Device names, IDs, menu numbers, commit hashes and available space will vary. Use the values on your screen.

## 1. Boot into the live console

Select the UEFI entry for the USB in the firmware boot menu. Start the default NixOS entry.

If the text is too small, optionally load a larger font in the live console (TTY). Rebooting clears the change.

```sh
sudo setfont latarcyrheb-sun32
```

At the live shell, run these commands one at a time.

```sh
test -d /sys/firmware/efi && echo 'UEFI detected'
```

```sh
findmnt --mountpoint /iso
```

Example output for a live USB on `sda1`

```text
UEFI detected
TARGET SOURCE    FSTYPE  OPTIONS
/iso   /dev/sda1 iso9660 ro,relatime
```

Expect `UEFI detected` and a mount row for `/iso`. If either is missing, reboot and check that you selected the USB in UEFI mode. The installer requires both checks to pass.

## 2. Connect to the network

For Ethernet, plug in the cable. For Wi-Fi, open NetworkManager.

```sh
sudo nmtui
```

Choose **Activate a connection**, select your network, enter its password, then choose **Back** and **Quit**. For a command-line alternative, replace the example network name and enter the password when prompted.

```sh
sudo nmcli radio wifi on
nmcli device wifi list
sudo nmcli --ask device wifi connect 'Your Wi-Fi name'
```

Example response from the last command after entering the password

```text
Device 'wlp2s0' successfully activated with '6d32ccad-1750-4bc2-8bb0-35321de21aa0'.
```

Check the connection and the HTTPS endpoints used to fetch the configuration and Nix packages.

```sh
nmcli device status
curl -fsS https://cache.nixos.org/nix-cache-info
git ls-remote https://github.com/pszponder/config.git refs/heads/main
```

Example output from the three checks, in order

```text
DEVICE   TYPE      STATE         CONNECTION
wlp2s0   wifi      connected     Home
enp0s31f6 ethernet disconnected  --

StoreDir: /nix/store
WantMassQuery: 1
Priority: 40

fa20351a6cda9375246054d01b572b673c849e39  refs/heads/main
```

Look for a connected device, cache information and a commit hash beside `refs/heads/main`. If a request fails, check the network and run `timedatectl status` to verify the clock before continuing.

## 3. Identify the drive before starting

```sh
lsblk -o NAME,TYPE,TRAN,MODEL,SERIAL,SIZE,FSTYPE,MOUNTPOINTS
ls -l /dev/disk/by-id/
```

Example with a USB installer and one internal SSD

```text
NAME        TYPE TRAN MODEL       SERIAL   SIZE FSTYPE  MOUNTPOINTS
sda         disk usb  FlashDrive  USB001  14.9G
└─sda1      part                           2.5G iso9660 /iso
nvme0n1     disk nvme ExampleSSD  ABC123 931.5G
├─nvme0n1p1 part                             1G vfat
└─nvme0n1p2 part                         930.5G ext4
```

The corresponding links from `ls -l` (permissions and timestamps omitted)

```text
nvme-ExampleSSD_ABC123       -> ../../nvme0n1
nvme-ExampleSSD_ABC123-part1 -> ../../nvme0n1p1
nvme-ExampleSSD_ABC123-part2 -> ../../nvme0n1p2
usb-FlashDrive_USB001-0:0    -> ../../sda
```

Here, `sda` contains the live USB. Choosing `nvme-ExampleSSD_ABC123` will erase both existing partitions on `nvme0n1`.

Write down the **model, serial number and size** of the target. Match its whole-disk name in the first command to the arrow destinations in the second. For example, a link ending in `-> ../../nvme0n1` points to the whole drive. A link ending in `nvme0n1p1` points to a partition. Several IDs can point to the same drive.

Exclude the USB containing `/iso`. If you cannot distinguish two drives, shut down and disconnect the other drive before proceeding.

## 4. Run the installer

Choose **one** method. Both use the live terminal and need no devenv or Just setup.

### Review the code first

Run each command separately. Press `q` to exit `less`. Check that `git status --short` prints nothing. The installer requires a clean checkout and works in a temporary copy.

```sh
sudo -i
git clone --branch main https://github.com/pszponder/config.git
cd config
git log -1 --oneline
less setup.sh nixconfig/install.sh
git status --short
bash setup.sh install
```

For an isolated local installation, `NIXOS_INSTALL_CACHE` can point to an absolute directory containing a signed Nix binary cache. This skips the network check. The live environment must already trust the signing key and have the locked flake sources available. Prepare the exact Disko and system outputs for the target before relying on this mode. The [ISO tests](testing.md#test-the-full-installer) demonstrate the setup.

Example of a clean checkout after closing `less`. The host menu appears immediately after the installer starts.

```text
# git status --short
# bash setup.sh install
1) kamigawa
2) tpx1
Host (number, Ctrl-C to cancel):
```

### Run directly from GitHub

This executes the current remote script as root and fetches `main` separately. Use it only if you trust the remote source.

```sh
curl -fsSL https://raw.githubusercontent.com/pszponder/config/main/nixconfig/install.sh | sudo bash
```

## 5. Select the host and disk

1. At **Host**, type the menu number and press Enter. Choose [kamigawa](../hosts/kamigawa/default.nix) or [tpx1](../hosts/tpx1/default.nix).
2. At **Disk**, enter the number beside the matching stable ID, size and model. The menu shows one ID per eligible drive.
3. The installer generates and stages the hardware and disk files, evaluates the host configuration and builds only the Disko script in the live store. A dirty Git tree warning is expected.
4. Check the host, full disk path, model, **serial number**, size and existing partitions in the summary against your notes.

Example session selecting `tpx1` and the SSD identified above. The numbers after the prompts are typed by the installer operator.

```text
1) kamigawa
2) tpx1
Host (number, Ctrl-C to cancel): 2
1) /dev/disk/by-id/nvme-ExampleSSD_ABC123 931.5G ExampleSSD
Disk (number, Ctrl-C to cancel): 1
Available live store space:
Filesystem      Size  Used Avail Use% Mounted on
overlay          16G  1.2G   15G   8% /nix/store
Evaluating tpx1 before changing any disk.
```

After Disko builds, expect a final check like this one. The installer waits at the last line.

```text
Host: tpx1
Disk: /dev/disk/by-id/nvme-ExampleSSD_ABC123
Layout: UEFI, LUKS2, ext4, zram
NAME        MODEL       SERIAL   SIZE FSTYPE MOUNTPOINTS
nvme0n1     ExampleSSD  ABC123 931.5G
├─nvme0n1p1                        1G vfat
└─nvme0n1p2                    930.5G ext4
WARNING: tpx1 will build after erasure. If the build fails, boot from the USB to retry.
WARNING: All data on this disk will be erased.
Erase /dev/nvme0n1? [y/N]
```

**To cancel at the erase prompt, type `n` or press Enter.** Expect `Cancelled. No disk changes.` You can stop here to rehearse the installation.

## 6. Confirm erasure and set the passphrase

**The installer erases the drive before the full system build.** Once it verifies the new mounts, it runs `nixos-install --flake` to build on the target disk. If the build fails, you may need the live USB to boot.

Check the device name against the disk summary. If every detail matches, type `y` or `Y` and press Enter. Any other response cancels the installation.

Enter a strong passphrase twice. Nothing appears as you type. Keep a recovery copy somewhere accessible without this machine. The installer uses this value for both LUKS and the initial password for `piotr`. The root password stays unset.

Expected prompts after the installer accepts the erase confirmation

```text
Choose a strong passphrase for LUKS, screen unlock and sudo.
Passphrase:
Confirm passphrase:
```

After the passphrases match, formatting can begin. Keep the machine powered and connected until you see `Installed kamigawa.` or `Installed tpx1.` followed by shutdown instructions.

Example success message for `tpx1`

```text
Installed tpx1. Power off, remove the ISO, then boot and enter your disk passphrase.
After boot, connect to the network and run as piotr: bash ~/repos/github/pszponder/config/setup.sh dots
```

## 7. Start the installed system

```sh
sudo poweroff
```

Wait until the machine shuts down, remove the USB and power on. Enter the disk passphrase at the graphical or text prompt. **Anyone who unlocks the disk enters the desktop as `piotr` automatically.** Use the same initial password for screen unlock and `sudo`.

Open a terminal on the desktop and check the host and root filesystem.

```sh
hostname
findmnt -no SOURCE,FSTYPE /
```

Expected output for the example installation

```text
tpx1
/dev/mapper/tpx1-crypt ext4
```

For `kamigawa`, expect `kamigawa` and `/dev/mapper/kamigawa-crypt ext4`.

Reconnect to the network and [set up dotfiles](first-boot.md#set-up-dotfiles) as `piotr`. Follow the [first boot checks](first-boot.md) to verify encryption, review the staged hardware files and optionally change login settings.

## If installation stops

- **No eligible disk** — Repeat the drive checks above. The installer skips read-only disks, mounted partitions, active swap or encryption mappings, ISO media and disks without a supported stable ID.
- **Busy target or mount error** — Inspect the live system with the commands below. The installer requires an empty, unmounted `/mnt`. Avoid deleting files or forcing an unmount if you are unsure what is mounted.
- **Build ran out of space before confirmation** — If you see `Building tpx1 before changing any disk`, you have an older installer. Reboot from the USB to clear the live store, reconnect and use the current installer. Expect `Evaluating` before the host name. If space still runs out, check memory and live store space below.
- **Failure after confirmation** — Assume the disk may already have changed. Record the error and inspect the mounts before deciding whether to retry. A fresh run can erase the drive again.

```sh
lsblk -o NAME,TYPE,RO,FSTYPE,MOUNTPOINTS
swapon --show
findmnt --mountpoint /mnt --submounts
ls -la /mnt
df -h /nix/store
free -h
```

For example, these rows from `lsblk` explain why a drive is missing from the menu after an interrupted installation.

```text
NAME             TYPE  RO FSTYPE      MOUNTPOINTS
nvme0n1          disk   0
├─nvme0n1p1      part   0 vfat        /mnt/boot
└─nvme0n1p2      part   0 crypto_LUKS
  └─tpx1-crypt   crypt  0 ext4        /mnt
```

Here the encrypted volume is open and both filesystems are mounted. On a fresh live boot with no target mounted, `findmnt --mountpoint /mnt --submounts` should print nothing and `ls -la /mnt` should list only `.` and `..`.
