# NixOS maintenance and recovery

For local changes, run these commands on the workstation you intend to change. For [remote maintenance](#update-a-remote-machine), use the controller checkout.

```sh
cd ~/repos/github/pszponder/config
devenv shell
cd nixconfig

hostname
git status --short
```

Review any [files staged during installation](first-boot.md#review-the-saved-configuration). Stage new configuration files so the flake can see them.

**Activation is local.** A hostname argument selects a configuration. To change another machine, use [remote maintenance](#update-a-remote-machine).

## Update a workstation

Skip the lock update for configuration-only edits. Both workstations share the lock file. Refreshing nixpkgs can change the kernel.

```sh
just update nixpkgs
git diff -- flake.lock
```

Use `just update` without an input to refresh all dependencies. The `just upgrade` shortcut also prompts for activation.

Prefer `nixos-unstable` for workstation packages. If a package fails there, select it explicitly from `stablePkgs` in [packages.nix](../modules/packages.nix) and document the failure. Only `devenv` and `cmake-language-server` currently use `nixos-26.11`. Update that branch separately with `just update nixpkgs-stable`.

After refreshing unstable, retry the affected packages without changing the system. Remove the corresponding `stablePkgs.` prefix for each package that builds and works again, then rebuild the host.

```sh
nix build --no-link --keep-going --inputs-from . nixpkgs#devenv nixpkgs#cmake-language-server
```

### Example configuration change

Review changes, validate the flake and compare the build with the running system. Run the preview in a terminal so sudo can prompt.

```sh
git diff HEAD
just validate
just diff
just preview
```

Inspect package changes and service restarts. To build another ready host without activating it, use `just build NAME`.

Temporary activation can interrupt your session. The boot default stays unchanged.

```sh
just test
```

Verify the changed feature before choosing a persistent activation.

| Command       | Effect                                                         |
| ------------- | -------------------------------------------------------------- |
| `just switch` | Activate now and set the boot default.                         |
| `just boot`   | Set the next boot default without changing the running system. |

After activation, check for failed services. A healthy result lists zero units.

```sh
systemctl --failed --no-pager
```

Reboot to verify kernel, early unlock or login changes. Commit the reviewed configuration and any intentional lock updates.

### Inspect the system

From `nixconfig/`, use `just hosts` to list templates, directly imported profiles and hardware readiness. Use `just status` to compare the active system, the system booted at startup and the system profile. A temporary activation may have no generation. Reboot to undo a temporary test. Rollback moves the persistent profile back one generation.

### Keep rollback options available

Inspect retained generations and preview the default 30-day cleanup.

```sh
just history
just gc-roots
just gc-preview
```

The boot menu keeps up to five generations. Older profiles can remain in the store. [Scheduled maintenance](../modules/maintenance.nix) also deduplicates store files.

**Deleted generations cannot be restored through rollback.** Cleanup can affect multiple profiles. Only run `just gc` after reviewing the preview. For a custom cutoff, use the same age for both commands, for example `just gc-preview 7d` and `just gc 7d`.

## Update a remote machine

Run these commands on the controller from `nixconfig/`. Use the same host directory and reviewed flake revision as for a local build. The target needs [key-only SSH and deployment trust](server-access.md), an accessible recovery console and an existing NixOS installation. No installation credentials or Disko scripts are used.

Replace `server01` with the configuration name. By default, SSH connects to `piotr@server01`. To use a different address, append a target such as `piotr@192.0.2.10` or `piotr@my-ssh-alias`. The installed hostname must still match `server01`.

| Command | Effect on the target |
| --- | --- |
| `just diff-remote server01` | Compare the local build with the running remote system. No upload, activation or sudo. |
| `just preview-remote server01` | Transfer missing signed paths and run `dry-activate`. Neither the running generation nor the boot default changes. |
| `just test-remote-config server01` | Temporarily activate the candidate. The next boot still uses the saved generation. |
| `just switch-remote server01` | Activate the candidate and make it the boot default. |
| `just rollback-remote server01` | Switch to the previous generation of the remote system profile. No local build or signing key is needed. |

The separate `just test-remote` command runs a disposable installation VM. It takes a storage mode, never a deployment target.

### Before switching

1. Verify the installed host's SSH fingerprint through a trusted channel. Test login with `ssh piotr@server01`. Use an SSH agent for encrypted keys. The recipes enforce strict host-key checks and noninteractive SSH login. They support `REMOTE_PORT`, `REMOTE_IDENTITY` and `REMOTE_KNOWN_HOSTS` for the same connection throughout the operation. Use an SSH config alias for paths with spaces.
2. Run `just validate` and review `just diff-remote server01`. If the controller no longer has the running closure, the diff shows added and removed store paths. A package diff can omit changes to service settings. Review the source changes too.
3. Run `just preview-remote server01`. The controller signs missing builds with `~/.config/nix/deploy-1.sec` or the path in `NIX_SIGNING_KEY`. The server must already trust the corresponding public key. Enter the remote sudo password when prompted.
4. Keep your existing session open. Run `just test-remote-config server01`, open a **new** SSH connection and check `systemctl --failed`, networking and the services you changed. A temporary activation can interrupt access and does not revert automatically.
5. With the same checkout and lock file, run `just switch-remote server01`. Verify SSH again. Reboot separately to test kernel, bootloader or early unlock changes when a recovery console is available.

### Recover a remote machine

- **Temporary activation failed.** Reboot into the unchanged boot default. If SSH is unavailable, use the provider or physical console. A profile rollback after a temporary test could move back one generation too far.
- **Persistent switch failed.** Inspect `ssh piotr@server01 'nix-env -p /nix/var/nix/profiles/system --list-generations'`. If the previous generation is the one you want, run `just rollback-remote server01`. The rollback requires SSH, sudo and a retained previous generation. If the machine cannot boot or accept SSH, choose a known working generation in the boot menu from the console.
- **Transfer failed.** Check the pinned host key, signing key permissions, trusted public key and free space. The activation step runs only after a successful transfer. Avoid disabling signature checks to retry.

Neither rollback nor a reboot restores application data. Back up stateful services before migrations and correct the checkout before the next switch.

## Troubleshooting and recovery

| Symptom | First steps |
| --- | --- |
| Host missing from `nix flake show` | Check the three host files with `git ls-files hosts/NAME`. Stage any missing files after reviewing them. |
| Option has conflicting definitions | Read both file paths in the error. If a shared value should allow host overrides, use `lib.mkDefault` there and a regular assignment in the host. |
| Security assertion fails | The error names the host and check. Find that name in [security.nix](../tests/security.nix) and trace the affected options through the imports. |
| A service fails after activation | Inspect `systemctl status UNIT` and `journalctl -b -u UNIT`, replacing `UNIT` with the service name. |
| A temporary test goes wrong | Reboot into the existing default generation. Check any persistent data the service changed. |
| The new default fails to boot | Select a known working generation in the systemd-boot menu. The configured timeout is only one second. |

After a bad switch, if the previous generation is the one you want, review `just status` and `just history`, then run `just rollback` from a working system. Check `just history`, correct the source files or restore the known working Git revision, and validate before switching again. A generation rollback leaves the checkout, home files, application databases and disk layout in place.

## Rootless containers

Run Podman and Compose as your regular user. Expect `true` from the rootless check.

```sh
podman info --format '{{.Host.Security.Rootless}}'
```

The system Podman socket is disabled. Before migrating from Docker, back up persistent data. Podman uses separate storage. Recreate containers, check socket clients and Compose projects, then log out and back in to refresh group membership.
