# Server storage and access

Choose a layout in the host's `default.nix` before installation. Workstations retain console unlock. Servers use the same UEFI layout and default to encrypted root.

| `machine.storage` | Root | How to boot |
| --- | --- | --- |
| `"console"` (default) | LUKS2 | Enter the passphrase on a local or provider console. |
| `"ssh"` | LUKS2 | Enter the passphrase over SSH in the initrd or use the console. |
| `"plain"` | **Unencrypted ext4** | Boot directly. Anyone with disk access can read all data. |

A rebuild cannot convert between plain and encrypted storage. Back up and plan a reinstall or data migration. Keep recovery console access until a complete reboot has been tested.

## Administration after boot

Servers enable key-only SSH on TCP 22. Workstations keep it disabled unless you set `machine.remoteAccess = true;` and provide `users.users.piotr.openssh.authorizedKeys.keyFiles = [ ./admin.pub ];` in the host configuration. This opens the firewall for SSH. Restrict upstream access to the management network. This option leaves workstation disk unlock local.

## SSH unlock

Example for a UEFI QEMU server with a virtio network adapter and DHCP. Use the actual network driver on physical hardware. Keep both private client keys on the administration machine. Add only the two public keys to Git.

```nix
{
  imports = [ ../../profiles/server.nix ];
  system.stateVersion = "26.11";
  machine.storage = "ssh";
  boot.initrd.availableKernelModules = [ "virtio_net" ];
  boot.initrd.network.ssh.authorizedKeyFiles = [ ./unlock.pub ];
  users.users.piotr.openssh.authorizedKeys.keyFiles = [ ./admin.pub ];
}
```

The USB installer generates a dedicated host key under `/etc/secrets/initrd/` before installing the bootloader. Record its SHA256 fingerprint from the trusted installer console. The key is copied into the **unencrypted boot image**. Never reuse it for normal SSH. A person who can modify the boot partition can also tamper with the unlock prompt.

Limit TCP 2222 to your management network upstream. The installed system firewall does not protect the early boot environment. Ensure the address is reachable during early boot and that the network driver and DHCP work before relying on it.

```sh
ssh -t -o IdentitiesOnly=yes -i ~/.ssh/unlock -p 2222 root@server.example.com
```

Compare the host fingerprint before accepting it. Stop if it differs. Enter the disk passphrase at the prompt. The early SSH session is restricted to the systemd password agent and closes during boot. After boot, connect as `piotr` on port 22 with the administration key. Root SSH is disabled then.

For an existing encrypted server, generate the dedicated identity once **on the server** before activating SSH unlock. From the reviewed `nixconfig/` checkout run `sudo bash -eu -c 'source scripts/credentials.sh && create_unlock_identity /'`. Save the fingerprint. Keep a known working boot generation available.

## Signed updates

Generate a dedicated Nix signing key once on the deployment machine, outside the checkout. Protect it like a root credential. A trusted signer can supply executable system code.

```sh
(
  umask 077
  set -Ce
  mkdir -p ~/.config/nix
  nix key generate-secret --key-name deploy-1 > ~/.config/nix/deploy-1.sec
  nix key convert-secret-to-public < ~/.config/nix/deploy-1.sec
)
```

Put the printed public value in `nix.settings.extra-trusted-public-keys = [ "deploy-1:..." ];` on the server before deploying updates. Install that trust through the initial configuration or a trusted local rebuild. Leave signature verification enabled and keep `piotr` out of `trusted-users`.

Use the [remote maintenance commands](maintenance.md#update-a-remote-machine) for updates. By default, they use `~/.config/nix/deploy-1.sec`. To choose a different key, export `NIX_SIGNING_KEY` with its absolute path. Use permissions 0600 or 0400. The [signed copy helper](../scripts/copy-signed.sh) creates an uncompressed temporary cache in `/tmp`, so allow space for the complete system closure. Use a dedicated signing key per trust boundary.

For a fresh installation, follow the [remote installation guide](install-remote.md).
