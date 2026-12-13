# Architecture and maintenance

Both workstations share one system profile. Each host chooses its desktop and hardware features. **Start with the smallest scope that needs the change.** A new terminal for both machines belongs in the shared desktop package list. A shortcut for GNOME belongs in the GNOME module.

[Find a file](#where-do-i-make-this-change) · [Extend the configuration](#extend-the-configuration) · [Update a workstation](#update-a-workstation) · [Choose checks](#choose-checks) · [Recover](#troubleshooting-and-recovery)

For Nix syntax and module examples, see [Reading this NixOS configuration](reading-nix.md). For a fresh installation, follow the [README](../README.md#install-from-a-minimal-nixos-usb).

## How the pieces fit together

The solid arrows show which inputs or modules each part uses. The dotted arrows show what the tests exercise.

```mermaid
flowchart TD
    F["flake.nix"] --> I["Inputs pinned by flake.lock"]
    F --> H["mkHost for each ready host"]
    H --> D["Generated hardware and disk files for that host"]
    H --> K["hosts/kamigawa/default.nix"]
    H --> T["hosts/tpx1/default.nix"]
    K --> G["GNOME, preferences and shortcuts"]
    T --> C["COSMIC, Kanata and fingerprint support"]
    K --> W["profiles/workstation.nix"]
    T --> W
    W --> S["Disko layout and encrypted login"]
    W --> A["Packages, services and maintenance"]
    W --> U["users/piotr.nix"]
    F --> Q["tests/default.nix"]
    Q -.-> B["Security settings for every host template"]
    Q -.-> V["Storage VM using modules/disk.nix"]
```

[flake.nix](../flake.nix) calls `mkHost` separately for each machine. Each call loads just the matching host directory, sets the hostname from its directory name and passes the flake inputs to modules. That lets the disk module use Disko and the package modules select tools from `llm-agents` for the machine’s architecture.

A **template** needs only `hosts/NAME/default.nix`. A **ready host** also has two generated files visible to Git. The flake exposes it as `nixosConfigurations.NAME`. This split lets the installer offer a new machine before its hardware is known.

| File in the host directory | Responsibility |
| --- | --- |
| `default.nix` | Handwritten imports, host overrides and the original installation’s `system.stateVersion`. |
| `hardware-configuration.nix` | Detected platform and drivers. The generator omits filesystems so Disko can define them once. |
| `disk.nix` | The physical drive’s stable path under `/dev/disk/by-id/`. Review this when replacing a drive. |

The shared [disk module](../modules/disk.nix) describes what goes on that drive. Disko uses the layout during installation and supplies filesystem settings for boot. A routine rebuild leaves the existing partition layout in place. Changing the layout on an installed machine requires a separate migration plan and backups.

## Where do I make this change?

| Change | Start here | Scope |
| --- | --- | --- |
| Select a desktop or override a shared default | [kamigawa](../hosts/kamigawa/default.nix) or [tpx1](../hosts/tpx1/default.nix) | One host |
| Change kernel selection, audio, networking or time zone | [Workstation profile](../profiles/workstation.nix) | Both |
| Configure fonts, locale or Nix caches | [Base module](../modules/base.nix) | Both |
| Install tools, desktop applications or launchers | [CLI packages](../modules/packages.nix), [desktop packages](../modules/desktop-packages.nix), [web apps](../modules/webapps/default.nix) | Both |
| Change boot appearance or login behavior | [Encrypted login](../modules/encrypted-login.nix) | Hosts with an interactive encrypted root |
| Change account permissions | [User module](../users/piotr.nix) | Both |
| Adjust shortcuts, favorites or wallpaper | [Keybindings](../modules/gnome/keybindings.nix), [preferences](../modules/gnome/preferences.nix), [wallpaper files](../assets) | GNOME |
| Change keyboard remapping | [Kanata keymap](../modules/kanata/kanata.kbd) | tpx1 |
| Change a shared service | [Printing](../modules/printing/default.nix), [Podman](../modules/podman.nix), [maintenance](../modules/maintenance.nix) | Both |
| Change development tools, hooks or commands | [devenv.nix](../devenv.nix), [justfile](../justfile) | Repository development shell |
| Change installation or hardware detection | [Installer](../install.sh), [hardware generator](../scripts/bootstrap-hardware.sh) | Fresh installations |
| Add a configuration check or VM assertion | [Security checks](../tests/security.nix), [disk test](../tests/disk.nix) | Test suite |

## Extend the configuration

### Add a package or service

For a shared command, add its package name to the existing list in `modules/packages.nix`. For a service, look for a NixOS module that configures the daemon, its files and startup behavior. Installing the executable alone may leave the service disabled.

For example, to enable the firmware update service on one host, create `modules/firmware.nix` with the following contents.

```nix
{
  services.fwupd.enable = true;
}
```

Add `../../modules/firmware.nix` to the host’s existing `imports` list. To share it later, move the import to `profiles/workstation.nix` and use `../modules/firmware.nix`. Paths are relative to the file containing the import. Run `git add modules/firmware.nix` so the flake sees the new file.

### Change a desktop

Follow [GNOME’s entry point](../modules/gnome/default.nix) for a desktop with several settings files or [COSMIC](../modules/cosmic.nix) for a small module. Keep the login manager and desktop session together. Replace the old desktop import in the host file and check that only the intended login manager is enabled. Verify login and screen locking after reboot.

### Add a host

1. Copy an existing host’s `default.nix` into a new directory under `hosts/`. Leave the generated hardware and disk files behind.
2. Choose the desktop and optional imports. Set `system.stateVersion` for the original installation. Keep it unchanged during routine upgrades.
3. Add the template to Git and run `just validate`. For a USB installation, make sure the branch the installer clones contains the new template.
4. Let the installer generate the two machine-specific files. For separate preparation on the target, use [the hardware generation instructions](../README.md#adding-a-host). The helper refuses to overwrite either file.
5. Review the generated files, especially the drive ID. Once Git sees them, run `just build NAME` with the new hostname.

## Update a workstation

Enter `devenv shell` from the checkout. Run `git status` first so you can distinguish existing work from the update. For a configuration-only edit, skip the dependency update.

1. **Select revisions.** Run `just update nixpkgs` to refresh the package source or `just update` for all flake inputs. Inspect `git diff -- flake.lock`. Both hosts share this lock file. The profile selects the latest kernel available in the pinned package set, so an update may change the kernel too.
2. **Evaluate.** Run `just validate`. Nix combines module settings and evaluates the checks. Fix conflicts before building.
3. **Build.** Run `just diff` to build the local configuration into the Nix store and compare its packages with the running system. The `result` symlink points to the build. Use `just build NAME` to check another ready host without activating it.
4. **Preview and try.** Run `just preview` to inspect the activation plan. Then use `just test` if you want to try it. This changes live services and may interrupt your session. The previous boot default remains available.
5. **Activate and verify.** Run `just switch` to activate and set the boot default. Reboot to verify a new kernel, early disk unlock or login manager. Check `systemctl --failed` and exercise the feature you changed. Review and commit the working configuration and any intentional lock file changes.

**Activation is local.** A hostname argument selects a configuration. Running `just switch tpx1` on kamigawa would apply tpx1’s configuration to kamigawa. Roll out shared updates on each machine from the same reviewed revision.

### Keep rollback options available

Use `just history` to inspect system generations. [Weekly garbage collection](../modules/maintenance.nix) prunes generations older than 30 days and reclaims unreferenced store paths. Before manual cleanup, inspect `just gc-preview` and `just gc-roots`. A build’s `result` link can keep packages alive. Defer `just gc` while you still need an older generation for recovery.

## Choose checks

| When | Check | What it establishes |
| --- | --- | --- |
| During an edit | `just check` | Evaluates flake outputs and security assertions. Incomplete hosts use placeholder hardware for these assertions. |
| Before applying changes | `just validate` | Adds formatting and lint checks. Use `just fmt` to rewrite formatting and review the diff. |
| After changing shared packages or modules | `just build NAME` for each ready host | Builds the complete system, including the selected desktop. |
| After storage changes | `just test-disk` on x86_64 Linux with KVM | Installs and boots a minimal VM, unlocks LUKS, checks mounts and zram, then switches configurations and checks persistence. |
| After installer changes | [Two-disk VM procedure](../README.md#test-the-full-installer) | Exercises cancellation, disk selection and the saved checkout. |

The storage VM imports the shared disk module directly. It skips the interactive installer and desktop. Test those paths separately when they change.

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

## Security decisions to revisit when maintaining hosts

- **Disk and login.** The EFI partition is unencrypted. LUKS2 protects root, including home directories and the Nix store, while the disk is locked. With automatic login enabled, anyone who unlocks the disk can enter Piotr’s desktop. See [passwords and automatic login](../README.md#changing-passwords-or-disabling-automatic-login) for independent password changes and the host override.
- **Credentials.** Keep passwords and private keys out of Nix expressions and repository assets. Referenced files can end up in the Nix store, where local users can read them. The VM passphrase in the disk test is disposable.
- **Binary caches.** [base.nix](../modules/base.nix) adds Numtide’s cache and its public signing key for prebuilt tools. Review changes to the cache URL and trusted keys together. Verify a replacement key independently before trusting it.
- **Services.** The security checks expect password-protected sudo, disabled SSH service, no globally opened firewall ports, local printing and rootless Podman. Review the intended exposure before changing these defaults. Keep the [printer certificate renewal instructions](../README.md#network-printing) with the operational checks.
