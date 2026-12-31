# Testing changes

From the repository root, enter the [development shell](development.md). Check the host mise version before running profile tests.

```sh
type -a mise
mise --version
mise bootstrap --help | grep -F -- --prune-dotfiles
```

The last command must print the flag. Version 2026.11.6 works. If an older development shell shadows the host binary, exit and re-enter it.

Before merging, complete [container setup](#container-setup) and run the suite. Run `just doctor` separately on a machine configured from this checkout.

```sh
just test-ci
just doctor
```

The [NixOS VM tests](../nixconfig/docs/testing.md) run separately and require an appropriate host.

## Choose a check

| Command | What a pass means |
| --- | --- |
| `just test` | Checks, profile transitions, interactive shells, theme and script tests pass without a container runtime. |
| `just check` | Local Markdown links and heading anchors resolve. Portable formatting and lint checks pass. NixOS modules and flake checks evaluate without building or activating a system. |
| `just test-profiles` | Real mise renders links and templates in temporary homes. It handles repeated applies, backup consent and refusal, role changes, and simulated Linux and NixOS markers. |
| `just test-shells` | Interactive Bash, Zsh and Fish load shared defaults, aliases or abbreviations, and helpers with optional integrations hidden. |
| `just test-theme` | Theme changes render in an isolated home with desktop commands mocked. |
| `just test-scripts` | Mocked commands confirm updater argument handling, activation consent, SSH overwrite protection and file launcher quoting. |
| `just test-containers` | The profile suite also passes in a disposable Ubuntu userspace with networking disabled. |
| `just test-ci` | `just test` and `just test-containers` pass. A missing container runtime or image fails the run. |
| `just doctor` | The current user's managed links resolve to this checkout, expected templates exist, required commands are available, mise trusts the configuration and Git hooks are executable. This read-only check runs separately. |

## Container setup

Choose one runtime. The default Ubuntu image uses read-only mounts for Nix-installed mise and jq. Pull the image once before testing offline.

**Podman**

```sh
podman pull docker.io/library/ubuntu:24.04
just test-containers
```

**Docker**

```sh
docker pull docker.io/library/ubuntu:24.04
CONTAINER_ENGINE=docker just test-containers
```

If either tool is outside the Nix store, use a local image containing Bash, GNU utilities, mise and jq. It must support an unprivileged user and executable temporary storage.

```sh
TEST_IMAGE=my-local-image just test-containers
```

The checkout is read-only. Tests install dotfiles in temporary homes and skip distribution packages and desktop startup. See [NixOS testing](../nixconfig/docs/testing.md) for VM and installer coverage.

## Investigating failures

- Run the failing recipe directly. For profile failures, inspect the last mise output printed by the harness. Reproduce with a temporary home before changing any real files.
- If `just doctor` reports missing links, compare `just info` and `just dots profile` with the checkout and profile you expect. Links to another checkout fail ownership checks. Review [profile recovery](../dotfiles/docs/mise-configuration.md#preview-and-recovery) before applying changes.
- If mise trust fails, [review the configuration](../dotfiles/README.md#preview-from-an-existing-checkout) before granting trust. For missing or non-executable hooks, follow the [Git hook guide](git-hooks.md). Rerun `just doctor` after the fix.
- A failing Nix evaluation can require fetching locked inputs. The offline setting applies to the profile tests and container. The full suite can still use the Nix cache.

## Manual workstation checks

Symlinked files can take effect as soon as you edit them. Keep an existing terminal open while testing fresh shells. Record the known-good revision and save local edits and writable configuration files before applying any changes.

- [ ] Review `just dots status` and `just dots diff`. Confirm the expected profile and inspect conflicts. Neither command applies changes.
- [ ] Open fresh shells. Check prompt rendering, history search, Git identity in a repository, and completion. Confirm existing SSH identities remain available without generating new keys.
- [ ] Open Neovim and VS Code. Check startup, Vim bindings and formatting on a scratch file. Verify Ghostty fonts and btop colors.
- [ ] On Noctalia, try the launcher, terminal, browser, file manager, workspace switching and light/dark themes. Press Super+Alt+T and use Noctalia's own light/dark switch. Both should change the theme, palette and wallpaper.
- [ ] For session changes, log out and back in after saving work. For system changes, review `just nix preview` first. Test activation separately with `just nix test` only when ready to change the running machine. Verify login and devices before making the change persistent.
- [ ] After a planned reboot, rerun `just doctor` and inspect `just dots diff` for unexpected drift.

## Recovery

For a bad link or template, restore the affected source from the known-good revision after saving newer edits. Review the dotfile diff, then reapply only the affected targets or restore the original files from bootstrap's printed backup directories. Open a fresh shell to verify recovery.

For a failed temporary NixOS activation, reboot into the previous boot default. If a switch changed the default, select a known-good generation in the boot menu and follow the [maintenance guide](../nixconfig/docs/maintenance.md). System generations do not restore user dotfiles.

## Server hardening

The development shell includes QEMU. On an x86 Linux host with access to `/dev/kvm`, verify acceleration with a paused, diskless VM. Expect `kvm support: enabled`.

```bash
devenv shell
printf "info kvm\nquit\n" | qemu-system-x86_64 -accel kvm -S -nodefaults -display none -monitor stdio -nic none
```

Run `bash scripts/test-harden.sh` for offline checks. For each fresh Ubuntu, Debian, Fedora and Arch systemd VM with console recovery, take a snapshot, then run the interactive integration test from the workstation.

```bash
bash scripts/test-harden-vm.sh admin@disposable-vm ~/.ssh/servers/test 22
```

Verify the reported firewall policy. Repeat after reboot. From a second machine, check that a temporary HTTP listener reachable before setup is blocked over IPv4 and IPv6. Restore the VM snapshot between scenarios. Repeat with a custom SSH port, generated key, restricted client subnet and optional server dotfiles. Verify a client outside the subnet cannot connect. For rollback, apply from an SSH session inside the VM and withhold confirmation. After five minutes compare SSH access and firewall rules with the original state. See [recovery instructions](server-hardening.md).
