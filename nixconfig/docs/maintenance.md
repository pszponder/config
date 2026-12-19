# Workstation maintenance and recovery

Run these commands on the workstation you intend to change.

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

`just gc-preview` and `just gc` default to the same 30-day cutoff as [weekly garbage collection](../modules/maintenance.nix). For a one-time seven-day cutoff, run `just gc-preview 7d` first, then `just gc 7d` to confirm cleanup. This can prune generations across multiple profiles and reclaim unreferenced store paths. You lose the option to roll back to deleted generations.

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
