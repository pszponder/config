# Testing changes

Run commands from the repository root in `devenv shell`. Start with the smallest suite covering your change. Before merging, run `just test-all`. On a machine configured from this checkout, follow with `just smoke`.

Install mise on the host before entering the shell. NixOS supplies it through the system configuration. The portable bootstrap also installs it when missing. Check that `mise bootstrap --help` lists `--prune-dotfiles` (tested with 2026.11.6). If an older development shell shadows the host binary, exit it and start `devenv shell` again. Use `type -a mise` to inspect PATH order.

| Command | What a pass means |
| --- | --- |
| `just check` | Portable formatting and lint checks pass. NixOS modules and flake checks evaluate without building or activating a system. |
| `just test-profiles` | Real mise renders links and templates in temporary homes. It handles repeated applies, backup consent and refusal, role changes, and simulated Linux and NixOS markers. |
| `just test-shells` | Interactive Bash, Zsh and Fish load shared defaults, aliases or abbreviations, and helpers with optional integrations hidden. |
| `just test-scripts` | Mocked commands confirm updater argument handling, activation consent, SSH overwrite protection and file launcher quoting. |
| `just test-containers` | The profile suite also passes in a disposable Ubuntu userspace with networking disabled. |
| `just test-all` | All five suites above pass. A missing container runtime or image fails the run. |
| `just smoke` | The current user's managed links resolve to this checkout, expected templates exist, and required commands are available. This read-only check runs separately. |

## Container setup

Install Podman or Docker on the host. The default test uses the local Ubuntu 24.04 image and the Nix store dependencies of mise and jq (both executables must resolve into the Nix store). Fetch the image once if needed.

```sh
podman pull docker.io/library/ubuntu:24.04
just test-containers
```

For Docker, use `docker pull docker.io/library/ubuntu:24.04` and `CONTAINER_ENGINE=docker just test-containers`. To use a local image with its own Bash, GNU utilities, mise and jq, set `TEST_IMAGE` to its name. This skips the Nix store mounts. The image must support an unprivileged user and an executable temporary filesystem.

The container receives the dotfiles directory and any tool mounts read-only. It writes to temporary storage and exits after the tests. The suite selects only dotfile and relevant hook stages. It does not install distribution packages, launch a desktop or boot NixOS. See [NixOS testing](../nixconfig/docs/testing.md) for VM and installer tests.

## Investigating failures

- Run the failing recipe directly. For profile failures, inspect the last mise output printed by the harness. Reproduce with a temporary home before changing any real files.
- For a smoke failure, check the reported profile, `DOTFILES_PROFILE`, local markers and link destinations. A second checkout will fail ownership checks if links still point at the original. Review [profile recovery](../dotfiles/docs/mise-configuration.md#preview-and-recovery) before applying changes.
- A failing Nix evaluation can require fetching locked inputs. The offline setting applies to the profile tests and container. The full suite can still use the Nix cache.

## Manual workstation checks

Symlinked files can take effect as soon as you edit them. Keep an existing terminal open while testing fresh shells. Record the known-good revision and save local edits and writable configuration files before applying any changes.

- [ ] Review `just dots status` and `just dots diff`. Confirm the expected profile and inspect conflicts. Neither command applies changes.
- [ ] Open fresh shells. Check prompt rendering, history search, Git identity in a repository, and completion. Confirm existing SSH identities remain available without generating new keys.
- [ ] Open Neovim and VS Code. Check startup, Vim bindings and formatting on a scratch file. Verify Ghostty fonts and btop colors.
- [ ] On Noctalia, try the launcher, terminal, browser, file manager, workspace switching and light/dark themes. Verify the wallpaper follows the theme.
- [ ] For session changes, log out and back in after saving work. For system changes, review `just nix preview` first. Test activation separately with `just nix test` only when ready to change the running machine. Verify login and devices before making the change persistent.
- [ ] After a planned reboot, rerun `just smoke` and inspect `just dots diff` for unexpected drift.

## Recovery

For a bad link or template, restore the affected source from the known-good revision after saving newer edits. Review the dotfile diff, then reapply only the affected targets or restore the original files from bootstrap's printed backup directories. Open a fresh shell to verify recovery.

For a failed temporary NixOS activation, reboot into the previous boot default. If a switch changed the default, select a known-good generation in the boot menu and follow the [maintenance guide](../nixconfig/docs/maintenance.md). System generations do not restore user dotfiles.
