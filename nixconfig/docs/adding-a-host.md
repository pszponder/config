# Add a workstation

The installer lists host templates. The flake exposes a buildable system once Git sees the template and both generated files. This example uses `sora` as the new hostname.

## 1. Create a template

From the repository root, run `devenv shell` and then `cd nixconfig`. Choose an unused name and copy only the template.

```sh
mkdir hosts/sora && cp hosts/kamigawa/default.nix hosts/sora/default.nix
cat hosts/sora/default.nix
```

Choose its desktop and optional features. The templates assume a fresh 26.11 installation. Keep the original `system.stateVersion` when adopting an existing system.

Compare [kamigawa](../hosts/kamigawa/default.nix) with [tpx1](../hosts/tpx1/default.nix) for optional imports. The directory name supplies the hostname.

```sh
git add hosts/sora/default.nix
git diff --cached -- hosts/sora
just validate
git ls-files hosts/sora
```

Expect only `hosts/sora/default.nix` at this stage. Commit the reviewed template before installing. The installer clones committed files and requires a clean local checkout.

## 2. Choose how to generate hardware files

The installer discovers each `hosts/NAME/default.nix` template before the hardware is known. [bootstrap-hardware.sh](../scripts/bootstrap-hardware.sh) generates two files beside it.

- `hardware-configuration.nix` describes detected hardware and drivers. It omits filesystem declarations because Disko supplies them.
- `disk.nix` stores the selected drive’s stable path under `/dev/disk/by-id/`. Review it when replacing a drive.

The flake exposes a host for builds once Git can see all three files. Until then, the template can appear in the installer even when `nix flake show` lists no corresponding system.

### Fresh USB installation

Follow the [USB guide](install.md). The direct command fetches `main`, so the template must already be on that branch. For a template on another published branch, use the review method and substitute the branch name in the clone command. Select `sora` from the menu. After installation, [review the staged files](first-boot.md#review-the-saved-configuration).

### Prepare on the target without formatting

Use this path to build before installing. On the target machine, [identify the whole drive](install.md#3-identify-the-drive-before-starting) and replace the example ID below. The helper refuses to replace either generated file.

```sh
just bootstrap-hardware sora /dev/disk/by-id/nvme-ExampleSSD_ABC123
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
