# Add a host

The installer lists host templates. The flake exposes a buildable system once Git sees the template and both generated files. This example uses `sora` as the new hostname.

Run `just nix hosts` from the repository root (`just hosts` inside `nixconfig/`). The profile column reports a direct server or workstation import. An indirect import may appear as `unknown`.

- `template` means the host has `default.nix` and still needs one or both generated files.
- `configured` means both `hardware-configuration.nix` and `disk.nix` exist locally. Stage new files before validating the flake. The listing checks file presence only.

## 1. Create a template

From the repository root, run `devenv shell` and then `cd nixconfig`. Choose an unused name and copy only the template.

```sh
mkdir hosts/sora && cp hosts/kamigawa/default.nix hosts/sora/default.nix
cat hosts/sora/default.nix
```

For a workstation, choose its desktop and optional features. The templates assume a fresh 26.11 installation. Keep the original `system.stateVersion` when adopting an existing system.

Compare [kamigawa](../hosts/kamigawa/default.nix) with [tpx1](../hosts/tpx1/default.nix) for optional imports. The directory name supplies the hostname.

For a headless server, replace the copied template with the following and place your SSH **public** key in `hosts/sora/admin.pub`. Add that file to Git alongside the template. Keep the private key on your administration machine.

```nix
{
  imports = [ ../../profiles/server.nix ];
  users.users.piotr.openssh.authorizedKeys.keyFiles = [ ./admin.pub ];
  system.stateVersion = "26.11";
}
```

Both profiles require UEFI. Servers default to console-unlocked LUKS2 and SSH on TCP 22 as `piotr`. The USB installer sets the initial sudo password. Review [server options](server-access.md) before [remote provisioning](install-remote.md).

```sh
git add hosts/sora/default.nix
if test -f hosts/sora/admin.pub; then git add hosts/sora/admin.pub; fi
git diff --cached -- hosts/sora
just validate
git ls-files hosts/sora
```

Expect `default.nix` and, for the server example, `admin.pub` at this stage. Commit the reviewed template before installing. The installer clones committed files and requires a clean local checkout.

## 2. Choose how to generate hardware files

The installer discovers each `hosts/NAME/default.nix` template before the hardware is known. [generate-hardware.sh](../scripts/generate-hardware.sh) generates two files beside it.

- `hardware-configuration.nix` describes detected hardware and drivers. It omits filesystem declarations because Disko supplies them.
- `disk.nix` stores the selected drive’s stable path under `/dev/disk/by-id/`. Review it when replacing a drive.

The flake exposes a host for builds once Git can see all three files. Until then, the template can appear in the installer even when `nix flake show` lists no corresponding system.

### Fresh USB installation

Follow the [USB guide](install.md) and select `sora`. The direct installer fetches `main`. For another published branch, use the review method and change the clone command. After installation, [review the staged files](first-boot.md#review-the-saved-configuration).

### Prepare on the target without formatting

Use this path to build before installing. On the target machine, [identify the whole drive](install.md#3-identify-the-drive-before-starting) and replace the example ID below. The helper refuses to replace either generated file.

```sh
just generate-hardware sora /dev/disk/by-id/nvme-ExampleSSD_ABC123
```

Expected output

```text
Review hosts/sora/{hardware-configuration,disk}.nix and add both files to Git.
```

## 3. Verify the build

Review the files before staging them. The USB installer already stages them in the saved checkout.

```sh
cat hosts/sora/{hardware-configuration,disk}.nix
git add hosts/sora/{hardware-configuration,disk}.nix
git ls-files hosts/sora
```

Expected file list

```text
hosts/sora/default.nix
hosts/sora/disk.nix
hosts/sora/hardware-configuration.nix
```

```sh
just validate
just build sora
readlink -f result
```

Expect a store path like `/nix/store/…-nixos-system-sora-…`. Building leaves the running system unchanged. Review and commit the generated files before sharing the configuration.
