# First boot

**Unlocking either workstation signs you in automatically as `piotr`.** Enter the disk passphrase at the [Plymouth screen](../modules/encrypted-login.nix) or text prompt.

Umbriel starts with Noctalia Shell. After logout, use Noctalia Greeter. The account password unlocks the screen and authenticates sudo. Automatic login can leave the keyring locked.

## Set up dotfiles

Connect to the network and open a terminal as `piotr`. Run the [dotfiles bootstrap](../../dotfiles/README.md) from the saved checkout without sudo.

```sh
cd ~/repos/github/pszponder/config
bash setup.sh dots
```

Follow the prompts for configuration backups and SSH keys, then open a new shell. If interrupted, repeat only the dotfiles step.

## Verify the installation

In the new shell, return to the saved checkout and run these read-only checks.

```sh
cd ~/repos/github/pszponder/config
just info
just doctor
just nix status
```

Confirm the hostname and profile match the machine. Review any failed services and check whether the active system matches the booted system. If the only missing items are Git hooks, follow the [hook setup guide](../../docs/git-hooks.md) and rerun `just doctor`. For other failures, see [diagnostics](../../docs/testing.md#investigating-failures).

## Changing passwords or disabling automatic login

LUKS and the account store independent credentials. A fresh install starts them with the same value. Running `passwd` changes only the account password. Changing the LUKS passphrase is a separate operation. A rebuild never synchronizes them or changes existing passwords.

To keep the graphical boot screen and require a desktop login, add `services.displayManager.autoLogin.enable = false;` to the host’s `default.nix` and [rebuild](maintenance.md).

## Verify encryption

Run these read-only checks on the installed machine.

```sh
lsblk -o NAME,TYPE,FSTYPE,MOUNTPOINTS
findmnt -no SOURCE,FSTYPE /
sudo cryptsetup status "$(hostname)-crypt"
swapon --show
```

Example excerpts for `tpx1`, with sizes and device numbers omitted

```text
nvme0n1p2      part  crypto_LUKS
└─tpx1-crypt   crypt ext4        /
/dev/mapper/tpx1-crypt ext4
/dev/mapper/tpx1-crypt is active and is in use.
  type:    LUKS2
```

Expect `swapon --show` to list `/dev/zram0`. Look for a `crypto_LUKS` partition containing `kamigawa-crypt` or `tpx1-crypt`. The mapping should be mounted at `/`, and `cryptsetup status` should report an active mapping of type `LUKS2`. If your mapping has a different name, use the name from `lsblk` in the status command.

The shared [Disko layout](../modules/disk.nix) uses two GPT partitions.

| Location | Storage | Encrypted? |
| --- | --- | --- |
| `/boot` | 1 GiB FAT32 EFI partition for systemd-boot | No |
| `/` | Remaining disk space, formatted as ext4 inside LUKS2 | Yes |
| `/home` and `/nix` | Directories on the root filesystem | Yes |
| Swap | Compressed RAM on `/dev/zram0` | No disk swap or hibernation |

## Review the saved configuration

The installer saves the selected Git branch with the [generated host files](adding-a-host.md) staged. Review them before committing. The standard HTTPS GitHub origin is retained. Other remote URLs and local credentials are omitted.

```sh
cd ~/repos/github/pszponder/config/nixconfig
git status --short
git diff --cached
```

For a newly added host, expect two staged additions like these. A reinstall may show modified files or no changes.

```text
A  hosts/tpx1/disk.nix
A  hosts/tpx1/hardware-configuration.nix
```

Compare the ID in `disk.nix` with the drive you selected. Check the detected hardware and review identifiers before sharing the files. Once satisfied, commit the staged changes locally. See [maintenance](maintenance.md) for subsequent rebuilds.
