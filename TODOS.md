# TODOs

## Next

- [ ] Verify system VM authentication after applying the libvirt group change and starting a new session.
- [ ] Test the reviewed checkout installation on a disposable UEFI VM, including cancellation and rollback.
- [ ] Offer separate LUKS and account passwords in the local installer. Document the effects on login and keyring unlock.
- [ ] Replace the generic greetd substitution with a contextual patch and review the nixos-anywhere SSH patch.

## Backlog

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
