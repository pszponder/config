# Architecture

Each host selects a [workstation](../profiles/workstation.nix) or [server](../profiles/server.nix) profile. Both import [common settings](../profiles/common.nix) for UEFI boot, storage, Nix, maintenance and the administrator account.

Keep hardware choices in the host directory. Put shared desktop packages in the workstation modules and user shortcuts in [Umbriel’s configuration](../../dotfiles/dots/umbriel/config.toml).

[Find a file](#where-do-i-make-this-change) · [Extend the configuration](#extend-the-configuration) · [Update a workstation](maintenance.md) · [Choose checks](testing.md) · [Recover](maintenance.md#troubleshooting-and-recovery)

For Nix syntax and module examples, see [Reading this NixOS configuration](reading-nix.md). For a fresh installation, follow the [USB installation guide](install.md).

## How the pieces fit together

The solid arrows show which inputs or modules each part uses. The dotted arrows show what the tests exercise.

```mermaid
flowchart TD
    F["flake.nix"] --> I["Inputs pinned by flake.lock"]
    F --> H["mkHost for each ready host"]
    H --> D["Generated hardware and disk files for that host"]
    H --> K["hosts/kamigawa/default.nix"]
    H --> T["hosts/tpx1/default.nix"]
    K --> G["Noctalia Shell, Greeter, Umbriel and Luciole"]
    T --> G
    T --> C["Kanata and fingerprint support"]
    K --> W["profiles/workstation.nix"]
    T --> W
    W --> S["Desktop login after disk unlock"]
    W --> P["profiles/common.nix"]
    R["profiles/server.nix"] --> P
    R --> SSH["Key-only SSH for piotr"]
    P --> L["UEFI, Disko and maintenance"]
    W --> A["Workstation packages and services"]
    P --> U["users/piotr.nix"]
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
| Configure workstation fonts or Nix caches | [Base module](../modules/base.nix) | Both |
| Install tools, desktop applications or launchers | [CLI packages](../modules/packages.nix), [desktop packages](../modules/desktop-packages.nix), [web apps](../modules/webapps/default.nix) | Both |
| Change boot appearance or login behavior | [Encrypted login](../modules/encrypted-login.nix) | Hosts with an interactive encrypted root |
| Change account permissions | [User module](../users/piotr.nix) | Both |
| Adjust the Noctalia desktop | [Shell, greeter, compositor and file manager](../modules/noctalia) | Both hosts |
| Change keyboard remapping | [Kanata keymap](../modules/kanata/kanata.kbd) | tpx1 |
| Change a shared service | [Printing](../modules/printing/default.nix), [Podman](../modules/podman.nix), [maintenance](../modules/maintenance.nix) | Both |
| Change development tools, hooks or commands | [devenv.nix](../../devenv.nix), [justfile](../justfile) | Repository development shell |
| Change installation or hardware detection | [Installer](../install.sh), [hardware generator](../scripts/bootstrap-hardware.sh) | Fresh installations |
| Add a configuration check or VM assertion | [Security checks](../tests/security.nix), [disk test](../tests/disk.nix) | Test suite |

## Extend the configuration

### Add a package or service

For a command needed on every machine, edit `modules/cli-tools.nix`. Workstation tools live in `modules/packages.nix`. For a service, look for a NixOS module that configures the daemon, its files and startup behavior. Installing the executable alone may leave the service disabled.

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

Follow [Add a host](adding-a-host.md) to create a template, generate hardware files and verify the build.

## Security decisions to revisit when maintaining hosts

- **Disk and login.** The EFI partition is unencrypted. LUKS2 protects root, including home directories and the Nix store, while the disk is locked. With automatic login enabled, anyone who unlocks the disk can enter Piotr’s desktop. See [passwords and automatic login](first-boot.md#changing-passwords-or-disabling-automatic-login) for independent password changes and the host override.
- **Credentials.** Keep passwords and private keys out of Nix expressions and repository assets. Referenced files can end up in the Nix store, where local users can read them. The VM passphrase in the disk test is disposable.
- **Binary caches.** [base.nix](../modules/base.nix) adds Numtide’s cache and its public signing key for prebuilt tools. Review changes to the cache URL and trusted keys together. Verify a replacement key independently before trusting it.
- **Services.** Both profiles require password-protected sudo. Workstations make one exception: the theme command's [browser colour helper](../modules/browsers/theme-policy.nix) runs as root without a password, and only with a six-digit hex colour. The security check matches that rule's full line, so any other passwordless rule fails it. Servers allow key-only SSH for Piotr on TCP port 22. Workstations default to SSH disabled and no globally opened firewall ports. Checks cover the selected SSH policy, local printing and rootless Podman. Review the intended exposure before changing these defaults. Keep the [printer certificate renewal instructions](../modules/printing/maintenance.md#renew-the-printer-certificate) with the operational checks.

## Maintaining desktop overrides

- [Encrypted login](../modules/encrypted-login.nix) controls the first login. [The Noctalia greeter](../modules/noctalia/greeter.nix) adapts greetd's initial session handling. When updating greetd, verify the first session after disk unlock and a fresh interactive login after logout before retiring the patch.
- [Desktop packages](../modules/desktop-packages.nix) owns application packaging. Keep user preferences in the workstation mise layer and browser policy in [the browser modules](../modules/browsers).
- GNOME reads the two Catppuccin images from `nixconfig/assets` inside the flake. Noctalia uses the portable copies under `dotfiles/dots/theme/themes/*/backgrounds`. Keep both sets identical so a standalone dotfiles checkout and the Nix flake can each resolve their own files.
