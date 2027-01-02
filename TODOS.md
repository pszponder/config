# TODOs

## Omarchy

- [ ] Investigate [clothbound](https://github.com/orcawhisperer/clothbound) EPUB and PDF reader

## Next

- [ ] Verify system VM authentication after applying the libvirt group change and starting a new session.
- [ ] Test the reviewed checkout installation on a disposable UEFI VM, including cancellation and rollback.
- [ ] Offer separate LUKS and account passwords in the local installer. Document the effects on login and keyring unlock.
- [ ] Replace the generic greetd substitution with a contextual patch and review the nixos-anywhere SSH patch.

## Backlog

- [ ] Verify `bash setup.sh lab` on a clean Ubuntu VM.
- [ ] Evaluate moving lab tools into separate opt-in mise profiles for defensive and offensive security. Reuse shared Linux tools and keep the Ubuntu check in the root launcher.
- [ ] Provide a portable container test image with mise and jq for hosts without Nix-installed tools.
- [ ] Use trusted binary caches for as much of each NixOS build as possible.
  - [ ] Measure both hosts from a fresh store after lockfile updates and compare closure sizes.
  - [ ] Test the upstream nixpkgs pins for Noctalia, Noctalia Greeter, Umbriel and its portal, and Luciole. Verify exact output paths against Noctalia Cachix and compare closure size before changing the pins.
  - [ ] Investigate the `librsvg` cache miss and check whether a compatible pin with a cached build resolves it.
  - [ ] Preserve encrypted-root auto-login while checking for an upstream replacement for the local `greetd` patch. Evaluate publishing the patched output and other custom outputs to a signed cache such as Cachix.
  - [ ] Review local packaging for Firefox, Neovim, VS Code, Discord, and Obsidian. Use cached outputs where they preserve the configured behavior, and consider publishing the full host closures for repeat installs.
- [ ] Before publishing, decide whether to keep the [disk serial number](nixconfig/hosts/tpx1/disk.nix) and [printer network details](nixconfig/modules/printing/default.nix) public. Preserve stable disk selection and review generated hardware files before staging.
- [ ] Verify boot menu rollback after activation.
- [ ] Check printer certificate expiry before renewal is due.
- [ ] Test automatic login, missing or expired boot credentials, keyring access and interactive authentication after logout in a disposable VM.
- [ ] Review system-wide trust in third-party caches. Document key verification and rotation.
- [ ] **Medium** — Evaluate Secure Boot with signed kernel and initrd images for `tpx1`. The unencrypted boot partition leaves the unlock prompt vulnerable to offline tampering. Test recovery and rollback before rollout.
- [ ] Separate development tools and optional services from the workstation baseline. Review per-host kernel choices and unfree package permissions.
- [ ] Automate lockfile update proposals, security checks, builds and closure comparisons. Keep activation manual.
- [ ] Document and rehearse recovery from LUKS header damage, boot failure, lost SSH access and signing key loss. Test restoring user data from backups.
- [ ] Measure boot times and closure sizes before changing service defaults or dependency pins.
- [ ] Change icon set
- [ ] Consider an optional repository cloning step during bootstrap.
- [ ] Review [TheBlackDon - Herdr Config](https://github.com/theblack-don/don-layout)
- [ ] Enable automatic VS Code light and dark themes.
- [ ] Apply dotfiles with mise from the existing `config/dotfiles/` directory. Verify that repeated runs preserve local changes.
- [ ] Keep SSH and GitHub authentication separate from installation.
- [ ] Review the local and remote installers for target identification, disk selection, erase confirmation and safe cancellation.
- [ ] Finalize the minimal ISO and nixos-anywhere guides for workstations, remote VMs and physical servers.

## Research

- [ ] Compare Helium and Zen with Firefox, including packaging and extension support.
- [ ] Explore [Noctalia plugins](https://noctalia.dev/plugins), agent and Tailscale integration, pinned apps, launcher search and commands.
- [ ] Revisit TPM unlock if interactive reboots become inconvenient.
- [ ] Look at [butterrepo](https://justaguy.dev/drew/butterrepo) and [donnix](https://github.com/theblack-don/donnix).

## Hardware verification

Keep physical machines on their current systems during testing. Do not format disks or reboot into installers.

- [ ] Verify full installation on Ubuntu Server and Ubuntu Desktop when hardware is available.
- [ ] Check Kamigawa for UEFI, kexec, networking and stable disk IDs. Document the USB fallback.
- [ ] Verify backups, recovery keys and console access before migration.
- [ ] Review Kamigawa hardware and disk files, then evaluate and build without activation.

## Colour themes

See [the theme guide](dotfiles/docs/theming.md) for supported apps and commands.

### Test on real machines

- [ ] **NixOS workstation (tpx1)**
  - [ ] Rebuild with the branch checked out. Run `umbriel config validate`.
  - [ ] Run `bash setup.sh dots` from the repository root and review the dry run first. Expect mise to warn that templates such as VS Code `settings.json` and `~/.codex/config.toml` were edited; let it overwrite them.
  - [ ] Run `theme toggle` and press Super+Alt+T. Check Ghostty, Neovim, bat, btop, fzf, Starship, VS Code, Zed, Obsidian, Herdr, a new Codex session, GTK apps, Noctalia's palette and mode, and the wallpaper.
  - [ ] Press Super+Shift+T. Check the fzf list starts on the current theme, the preview swatches render in Ghostty, Esc changes nothing and Enter applies.
  - [ ] Switch with Noctalia's own light or dark toggle. Expect the default theme for that mode to follow, with no loop.
  - [ ] Log out and in. Expect Noctalia's `started` hook to run `theme sync` with the same theme.
  - [ ] Run `theme activate zed`, `obsidian`, `herdr`, `claude` and `pi` once each, then switch again.
  - [ ] Install a gallery theme with `theme install <git-url>`, apply it, then `theme remove` it.
- [ ] **Browsers on NixOS**
  - [ ] Run `sudo -l` and check that the only passwordless line is `theme-browser-policy` with six hex digits.
  - [ ] Firefox: confirm Pywalfox is installed and connected to its native host (the add-on's settings show it). Switch themes with Firefox open. Related: the NixOS item "Investigate why extensions are missing".
  - [ ] Chromium or Chrome: check `chrome://policy` shows `BrowserThemeColor` and the toolbar changes while the browser is running.
  - [ ] Dark Reader: set _Automation → System colour scheme_ once and confirm pages follow the mode.
- [ ] **Omarchy** (`bash setup.sh dots --role workstation --desktop omarchy`)
  - [ ] Confirm the dotfiles' `.bashrc`, Ghostty and btop configs are linked and Omarchy's shell environment still loads.
  - [ ] Pick a theme in Omarchy's menu. Expect dotfiles apps to follow and Omarchy not to be called back.
  - [ ] Run `theme set <name>` for a dotfiles-only theme. Expect it linked into `~/.config/omarchy/themes` and applied by Omarchy. Setting the same theme twice must not change the wallpaper.
  - [ ] Confirm `theme list` shows Omarchy's themes and VS Code is left to the theme command.
- [ ] **Server or Ubuntu CLI-only**: run `theme toggle` over SSH and `theme osc` in the session. Expect CLI apps only and no errors from missing desktop tools. Without fzf, `theme menu` shows a numbered list.

### Known risks to watch

- The sudo security check in [security.nix](nixconfig/tests/security.nix) matches the rendered sudoers line exactly, including whitespace. If a nixpkgs update changes that formatting, `nix flake check` fails; update the expected line after confirming the rule is still that narrow.
- Removed links in a mise group shared between profiles, such as `environment.d`, may not be pruned. Bootstrap's `prune_profile_links` retires the known ones only with an explicit `--role`.
- Noctalia IPC, Pywalfox's native host path and Chrome's `--refresh-platform-policy` were checked against documentation and source, not against running programs.
- On non-NixOS machines that are not Omarchy, Firefox needs `pipx install pywalfox` and `pywalfox install`, and Chromium browsers are left alone because there is no policy helper.
