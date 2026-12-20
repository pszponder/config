# NixOS maintenance and recovery

For local changes, run these commands on the workstation you intend to change. For [remote maintenance](#update-a-remote-machine), use the controller checkout.

```sh
cd ~/repos/github/pszponder/config
devenv shell
cd nixconfig
just
```

Check `hostname` and `git status --short` before editing. A clean checkout prints no status lines. Review any [files staged during installation](first-boot.md#review-the-saved-configuration) first. Stage new configuration files so the flake can see them.

## Update a workstation

For a configuration-only edit, skip step 1.

1. **Select revisions.** Run `just update nixpkgs` to refresh the package source or `just update` for all flake inputs. Inspect `git diff -- flake.lock`. Both hosts share this lock file. The profile selects the latest kernel available in the pinned package set, so an update may change the kernel too.
2. **Evaluate.** Run `just validate`. Nix combines module settings and evaluates the checks. Fix conflicts before building.
3. **Build.** Run `just diff` to build the local configuration into the Nix store and compare its packages with the running system. The `result` symlink points to the build. Use `just build NAME` to check another ready host without activating it.
4. **Preview and try.** Run `just preview` to inspect the activation plan. Then use `just test` if you want to try it. This changes live services and may interrupt your session. The previous boot default remains available.
5. **Activate and verify.** Run `just switch` to activate and set the boot default. Reboot to verify a new kernel, early disk unlock or login manager. Check `systemctl --failed` and exercise the feature you changed. Review and commit the working configuration and any intentional lock file changes.

**Activation is local.** A hostname argument selects a configuration. Running `just switch tpx1` on kamigawa would apply tpx1’s configuration to kamigawa. Roll out shared updates on each machine from the same reviewed revision.

### Example configuration change

Run each command after reviewing the previous result.

```sh
git diff HEAD
just validate
just diff
just preview
just test
```

Validation should exit successfully. Look for package changes in the diff and services scheduled for restart in the preview. At the temporary activation prompt, enter `y` only when ready to interrupt those services. Without Just, use `sudo nixos-rebuild test --flake .`.

After verifying the change, make it the boot default.

```sh
just switch
systemctl --failed --no-pager
```

A healthy system should report a summary like this after activation and again after reboot.

```text
0 loaded units listed.
```

The shortcut `just upgrade` updates all inputs and prompts to switch. Use the separate steps above when you want to inspect the lock file and test before activation.

### Keep rollback options available

Use `just history` to inspect system generations and `just gc-roots` to see what keeps builds alive, including a build’s `result` link.

The systemd-boot menu keeps up to five generations. Older retained profiles can still exist in the Nix store. Weekly store optimization is scheduled for Tuesday at 03:45 local time to deduplicate identical files.

`just gc-preview` and `just gc` default to the same 30-day cutoff as [weekly garbage collection](../modules/maintenance.nix). For a one-time seven-day cutoff, run `just gc-preview 7d` first, then `just gc 7d` to confirm cleanup. This can prune generations across multiple profiles and reclaim unreferenced store paths. You lose the option to roll back to deleted generations.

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

After a bad switch, if the previous generation is the one you want, run `sudo nixos-rebuild switch --rollback` from a working system. Check `just history`, correct the source files or restore the known working Git revision, and validate before switching again. A generation rollback leaves the checkout, home files, application databases and disk layout in place.
