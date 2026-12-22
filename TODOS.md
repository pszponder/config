# TODOs

## Portable CLI and desktop profiles

- [x] Keep mise's Linux/NixOS package selection independent of machine role. Persist server or workstation and optional Noctalia integration locally. Default unknown hosts to CLI only.
- [x] Use Catppuccin Mocha for shared CLI tools.
- [x] Scope graphical apps and font installation to workstations. Keep wallpaper deployment, Umbriel bindings and Noctalia templates out of server installs.
- [x] Test isolated server, generic workstation and Noctalia installs, including repeated applies and dry runs.
- [x] Exercise CLI and desktop dotfiles in an Ubuntu 24.04 container. Check the tpx1 installation and evaluate the Kamigawa and server NixOS fixtures.
- [ ] Verify full installation on Ubuntu Server and Ubuntu Desktop and on Kamigawa when hardware is available.
- [x] Extend `dotfiles/bootstrap.sh`, installer argument handling and mise profile selection for `./bootstrap.sh --role workstation --desktop omarchy`. Persist the choice, reject desktop flags on servers and preserve NixOS defaults, generic workstations and CLI-only unknown hosts. Keep package selection independent.

## Color Theme
- [ ] In the main branch, create a simpler theme switcher, only use a single light/dark color theme (catppuccin?) across the repo

## Visual theme and wallpaper pickers

- [ ] Package Walker and Elephant for NixOS workstations. Reuse Omarchy's existing services and keep Noctalia or the desktop's native launcher on `Mod+Space`.
- [ ] Adapt [Omarchy's Elephant menus](https://github.com/omacom/omarchy/tree/master/default/elephant) for searchable theme and wallpaper pickers. Retain the upstream license notice for copied code.
- [ ] Discover presets and imported themes through the existing `theme` command. Show the active theme and preview the selected wallpaper, with a fallback for missing images.
- [ ] Support multiple backgrounds per theme in `dotfiles/themes/<id>/backgrounds/`. Remember each theme's selected wallpaper per machine and allow changing it independently of the palette.
- [ ] Style Walker's preview layout with the active palette. Bind `Mod+Shift+T` to `theme picker` and `Mod+Shift+B` to `theme wallpaper`.
- [ ] Route selections through the theme manager and desktop adapters. Keep `theme menu` and the fzf fallback for servers and desktops without Walker, Elephant or layer-shell support.
- [ ] Test previews, keyboard navigation, cancellation and persistence on Noctalia, Omarchy and another Wayland desktop. Verify the headless fallback and update [the theme guide](dotfiles/docs/themes.md).

## Repository

- [ ] F4 — Test successful SSH key creation with a mock ssh-keygen, including arguments and file permissions.
- [ ] F5 — Test profile precedence across bootstrap, miserc.toml and the smoke check, including conflicting markers.
- [ ] F6 — Provide a portable container test image with mise and jq for hosts without Nix-installed tools.
- [ ] F7 — Check local Markdown links and heading anchors automatically.
- [x] Document configuration ownership and validation in the root README.

## NixOS

- [ ] Use trusted binary caches for as much of each NixOS build as possible.
  - [ ] Audit cache coverage from a fresh store for `tpx1` and for `kamigawa` once its host configuration is complete. Repeat after lockfile updates and distinguish source compilation from wrapping and system assembly.
  - [ ] Test the upstream nixpkgs pins for Noctalia, Noctalia Greeter, Umbriel and its portal, and Luciole. Verify exact output paths against Noctalia Cachix and compare closure size before changing the pins.
  - [ ] Investigate the `librsvg` cache miss and check whether a compatible pin with a cached build resolves it.
  - [ ] Preserve encrypted-root auto-login while checking for an upstream replacement for the local `greetd` patch. Evaluate publishing the patched output and other custom outputs to a signed cache such as Cachix.
  - [ ] Review local packaging for Firefox, Neovim, VS Code, Discord, and Obsidian. Use cached outputs where they preserve the configured behavior, and consider publishing the full host closures for repeat installs.
- [ ] Evaluate [ROM](https://github.com/manic-systems/rom) for NixOS builds, rebuilds and switches.
- [ ] Configure Firefox.
  - [ ] Restore previous tabs on startup.
  - [ ] Enable vertical tabs.
  - [ ] Remove shortcuts and widgets from the new tab page.
  - [ ] Investigate why extensions are missing.
- [ ] Compare third-party flakes for Helium and Zen.
  - [ ] Decide whether Firefox alone meets my needs.
  - [ ] Use AI to review third-party flakes for security issues before adopting them.
  - [ ] Explore Firefox CSS for a minimal layout with a toggle to auto-hide the address bar.

### NixOS security review (2026-12-20)

Betterleaks found no leaks in the locally available Git history for `nixconfig/`. Both [devenv hooks](devenv.nix) were installed for staged changes and pushed history. The cache verification keys, printer certificate and SSH fixture key are public. The fixed VM passphrase is test-only. The review found no production credentials requiring rotation.

#### Phase 1 — Immediate security and reliability

- [ ] **High** — Remove permanent [libvirtd membership](nixconfig/modules/virtualisation.nix) for `piotr`. Polkit grants system VM management without authentication, giving applications in the automatic desktop session root-equivalent privileges. Verify that system VM management prompts for authentication or use session VMs.
- [x] **Medium** — Move the [remote installer's](nixconfig/scripts/remote.sh) plaintext LUKS key, account hash, private keys and any images containing them out of disk-backed `/tmp`. Verify private memory-backed storage, available space and cleanup on failure.
- [ ] Before publishing, decide whether to keep the [disk serial number](nixconfig/hosts/tpx1/disk.nix) and [printer network details](nixconfig/modules/printing/default.nix) public. Preserve stable disk selection and review generated hardware files before staging.
- [x] Add targeted [ignore rules](.gitignore) for local credentials, private keys and signing keys. Keep public keys and certificates trackable.
- [x] Extend [security checks](nixconfig/tests/security.nix) to cover passwordless sudo rules, automatic login only with console LUKS, loopback trust and the workstation Podman DNS exception.
- [ ] Add a libvirt privilege regression check when changing VM authorization.
- [x] Limit systemd-boot to five generations on the 1 GiB EFI partition.
- [ ] Verify boot menu rollback after activation.
- [x] Schedule weekly Nix store optimization alongside [garbage collection](nixconfig/modules/maintenance.nix).
- [x] Increase the [printer setup](nixconfig/modules/printing/default.nix) retry interval to 30 minutes.
- [ ] Check printer certificate expiry before renewal is due.

#### Phase 2 — Authentication and supply-chain hardening

- [ ] **Medium** — Revisit the [local installer's](nixconfig/install.sh) shared initial LUKS and account password. Offer separate credentials as the remote installer does. Document how this affects automatic login, keyring unlock and password changes.
- [ ] **Medium** — Replace the [remote bootstrap command](nixconfig/docs/install.md) that runs mutable `main` as root and fetches it again. Verify one reviewed revision and run the installer from that checkout.
- [ ] **Medium** — Replace the [greetd patch](nixconfig/modules/noctalia/greeter.nix) targeting a generic `false` argument with a contextual patch while waiting for upstream support. Review the [nixos-anywhere SSH patch](nixconfig/scripts/anywhere.nix) for similar upgrade risks.
- [ ] Test automatic login, missing or expired boot credentials, keyring access and interactive authentication after logout in a disposable VM.
- [ ] Review system-wide trust in third-party caches. Centralize URLs and public keys shared by [base.nix](nixconfig/modules/base.nix) and [install.sh](nixconfig/install.sh). Document key verification and rotation.

#### Phase 3 — Longer-term improvements

- [ ] **Medium** — Evaluate Secure Boot with signed kernel and initrd images for `tpx1`. The unencrypted boot partition leaves the unlock prompt vulnerable to offline tampering. Test recovery and rollback before rollout.
- [ ] Separate development tools and optional services from the workstation baseline. Review per-host kernel choices and unfree package permissions.
- [ ] Automate lockfile update proposals, security checks, builds and closure comparisons. Keep activation manual.
- [ ] Document and rehearse recovery from LUKS header damage, boot failure, lost SSH access and signing key loss. Test restoring user data from backups.
- [ ] Measure boot times and closure sizes before changing service defaults or dependency pins.

## Noctalia
- [ ] Change icon set
- [ ] Investigate plugins (ex. ai usage, cursors, etc.) maybe look online for recommended plugins. https://noctalia.dev/plugins
  - [ ] Is there an agent plugin like in Omarchy, can I take the omarchy plugin and copy it / create my own noctalia plugin?
  - [ ] What about a tailscale plugin?
- [ ] App bar
  - [ ] Pin apps on the bottom pane
  - [ ] Switch from using dots to bubbles to indicate number of running application instances
- [ ] Noctalia App Menu
  - [ ] Can I search websites?
  - [ ] Can I execute terminal commands?

## Dotfiles

- [ ] Update the login menu to be less busy
- [ ] during bootstrap, access a list of repos to clone down?
- [ ] Review [TheBlackDon - Herdr Config](https://github.com/theblack-don/don-layout)
- [ ] rebase by default: `git config set --global pull.rebase true`
- [ ] Enable vscode light/dark modes (auto-detection)

```json
{
  "window.autoDetectColorScheme": true,
  "workbench.preferredDarkColorTheme": "Default Dark Modern",
  "workbench.preferredLightColorTheme": "Default Light Modern"
}
```

- [ ] Add agent harness aliases: See below:

```sh
# =====================================================================
# AI CLI aliases  (put in ~/.bashrc, ~/.zshrc, or a sourced dotfile)
# =====================================================================
# Notes:
#  - cc shadows the C compiler in INTERACTIVE shells only. make/cmake/
#    scripts are unaffected. For C work use: gcc, clang, \cc, command cc
#  - Verify flags against `claude --help` / `codex --help`; they change.

# ---------------------------------------------------------------------
# Claude Code
# ---------------------------------------------------------------------
alias cc='claude'
alias c='claude'                                   # optional single-letter; check `type c` first

# Sessions
alias ccc='claude --continue'                      # resume latest session in this dir
alias ccr='claude --resume'                        # pick a past session

# Headless / scripting
alias ccp='claude -p'                              # one-shot: ccp "explain this error"
alias ccj='claude -p --output-format json'         # structured output

# Models
alias cco='claude --model opus'
alias ccs='claude --model sonnet'
alias cch='claude --model haiku'

# Permission modes
alias ccplan='claude --permission-mode plan'           # read-only planning
alias ccedit='claude --permission-mode acceptEdits'    # auto-accept file edits
alias ccyolo='claude --dangerously-skip-permissions'   # sandbox/container ONLY

# Maintenance
alias ccu='claude update'
alias ccd='claude doctor'
alias ccm='claude mcp'

# Functions
ccq()   { claude -p "$@"; }                        # git diff | ccq "review this"
ccrev() { git diff --staged | claude -p "Review this diff for bugs, edge cases, and style issues"; }
cccm()  { git diff --staged | claude -p "Write a concise conventional commit message for this diff"; }
ccerr() { claude -p "Explain this error and suggest a fix"; }      # make 2>&1 | ccerr
ccw()   { git worktree add "../$1" -b "$1" && cd "../$1" && claude; }   # new worktree + Claude

# ---------------------------------------------------------------------
# Codex CLI
# ---------------------------------------------------------------------
alias cx='codex'
alias cxe='codex exec'                             # non-interactive: cxe "prompt"
alias cxr='codex resume'
alias cxm='codex --model'                          # cxm <model-name>

# Profiles: ~/.codex/<name>.config.toml  (only values that differ from base)
#   e.g. ~/.codex/deep-review.config.toml:
#        model = "gpt-5.5"
#        model_reasoning_effort = "xhigh"
alias cxd='codex --profile deep-review'            # heavy model, high reasoning
alias cxf='codex --profile fast'                   # small model, quick tasks

# Approval / sandbox modes
alias cxauto='codex --full-auto'
alias cxyolo='codex --dangerously-bypass-approvals-and-sandbox'   # containers/VMs ONLY

# Functions
cxrev() { git diff --staged | codex exec "Review this diff for bugs and style issues"; }

# ---------------------------------------------------------------------
# Both
# ---------------------------------------------------------------------
ask2() {                                           # ask2 "why does this segfault?"
  echo "=== Claude ==="; claude -p "$@"
  echo; echo "=== Codex ==="; codex exec "$@"
}

# ---------------------------------------------------------------------
# Codex model selection reference
# ---------------------------------------------------------------------
#  Per run : codex --model <name>
#            codex --config model='"<name>"'      (value is TOML, keep inner quotes)
#  Default : model = "<name>" in ~/.codex/config.toml (or project .codex/config.toml)
#  Profile : codex --profile <name>  -> ~/.codex/<name>.config.toml
#  Precedence: CLI flags > profile > project config > user config
#  Current model names: https://developers.openai.com/codex/models

# ---------------------------------------------------------------------
# Compiler reference
# ---------------------------------------------------------------------
#  cc = system default C compiler (symlink). Usually gcc on Linux, clang on macOS.
#  Check: readlink -f "$(command -v cc)" ; cc --version
#  Real compilers still work regardless of aliases: gcc, clang
#  fish users: use `abbr -a cc claude` for an expandable abbreviation.

# ---------------------------------------------------------------------
# OpenCode
# ---------------------------------------------------------------------
alias oc='opencode'

# Sessions
alias occ='opencode --continue'                    # resume latest session in this dir
alias ocr='opencode --session'                     # pick/attach to a specific session

# Headless / scripting
alias ocp='opencode run'                           # one-shot: ocp "explain this error"
alias ocj='opencode run --format json'             # structured output

# Models & modes
alias ocm='opencode --model'                       # ocm provider/model
alias ocplan='opencode --agent plan'               # read-only planning agent (if configured)
alias ocweb='opencode web'                         # launch web UI
alias ocserve='opencode serve'                     # headless server

# Maintenance
alias ocu='opencode upgrade'
alias ocmcp='opencode mcp'

# Functions
ocq()   { opencode run "$@"; }                     # git diff | ocq "review this"
ocrev() { git diff --staged | opencode run "Review this diff for bugs, edge cases, and style issues"; }
occm()  { git diff --staged | opencode run "Write a concise conventional commit message for this diff"; }
ocerr() { opencode run "Explain this error and suggest a fix"; }   # make 2>&1 | ocerr
ocw()   { git worktree add "../$1" -b "$1" && cd "../$1" && opencode; }

# ---------------------------------------------------------------------
# Pi (coding agent harness)
# ---------------------------------------------------------------------
# Note: check `type pi` first (usually safe on Linux unless you use a pi calc tool)
alias pi='pi'                                      # no-op; keeps namespace explicit

# Sessions
alias pic='pi --continue'                          # resume latest session in this dir
alias pir='pi --resume'                            # pick a past session

# Headless / scripting
alias pipr='pi -p'                                 # one-shot: pipr "explain this error" (avoids shadowing Python's pip)
alias pij='pi -p --mode json'                      # structured JSON event stream

# Models
alias pim='pi --model'                             # pim provider/model

# Functions
piq()   { pi -p "$@"; }                            # git diff | piq "review this"
pirev() { git diff --staged | pi -p "Review this diff for bugs, edge cases, and style issues"; }
picm()  { git diff --staged | pi -p "Write a concise conventional commit message for this diff"; }
pierr() { pi -p "Explain this error and suggest a fix"; }          # make 2>&1 | pierr
piw()   { git worktree add "../$1" -b "$1" && cd "../$1" && pi; }

# ---------------------------------------------------------------------
# Multi-CLI comparison (updated)
# ---------------------------------------------------------------------
askall() {                                         # askall "why does this segfault?"
  echo "=== Claude ==="; claude -p "$@"
  echo; echo "=== Codex ==="; codex exec "$@"
  echo; echo "=== OpenCode ==="; opencode run "$@"
  echo; echo "=== Pi ==="; pi -p "$@"
}
```



## Bootstrap and installation

- [x] Test [nixos-anywhere](https://github.com/nix-community/nixos-anywhere) in a disposable QEMU VM before installing on physical hardware.
  - [x] Verify the target host and virtual disk before erasing it. Install over SSH using the existing Disko layout.
  - [x] Provision LUKS and account credentials without storing secrets in Git or the Nix store.
  - [x] Unlock the VM from its console after reboot and verify login and sudo.
  - [x] Enable key-only SSH for the VM and verify access after reboot. Keep SSH disabled by default on workstations.
  - [x] Test a remote `nixos-rebuild` update and rollback over SSH. Verify that user data survives both.
- [x] Support restricted initrd SSH unlock for encrypted servers.
- [x] Verify signed Nix store transfers without granting the deployment user daemon trust.
- [ ] Add an optional `just bootstrap` for the regular user after first login.
- [ ] Apply dotfiles with mise from the existing `config/dotfiles/` directory. Verify that repeated runs preserve local changes.
- [ ] Keep SSH and GitHub authentication separate from installation.

### Phase 7 — Production readiness

Keep physical machines running their current systems during this phase. Do not reboot into an installer, format disks or install NixOS on physical hardware.

- [ ] Review the local and remote installers for target identification, disk selection, erase confirmation and safe cancellation.
- [ ] Check `kamigawa` from Arch Linux for kexec support, UEFI boot, network connectivity and stable disk IDs. Record any blockers and the minimal USB fallback.
- [ ] Review SSH keys, LUKS unlock and recovery procedures. Verify backups and console access before scheduling a migration.
- [ ] Finalize the minimal ISO and nixos-anywhere guides for workstations, remote VMs and physical servers.
- [ ] Verify `kamigawa`'s hardware and disk configuration, then evaluate and build the full workstation configuration without activating it.
- [ ] Run `just validate` from `nixconfig/`, review the deployment changes for secrets and unrelated edits, and commit the reviewed changes.

## Someday

- [ ] Revisit TPM-based unlocking if interactive reboots become inconvenient.

## Inspiration

Review these projects for ideas to adopt.

- [ ] [butterrepo](https://justaguy.dev/drew/butterrepo) -> Part of [Butterbian](https://butterbian.org/)
- [x] [Omarchy](https://github.com/omacom/omarchy) workstation profile
- [ ] [TheBlackDon - donnix](https://github.com/theblack-don/donnix)

## Completed

### Repository

- [x] Combined and published both repositories, migrated tpx1 and kamigawa, verified links and rebuilds, and archived the original repositories.
- [x] Added Glow for reading Markdown in the terminal.

### NixOS

#### Phase 1 — Prove the storage layout in a disposable VM

Verified in a disposable UEFI VM using the minimal ISO, the shared disk module and the piotr account. Both desktop configurations were evaluated separately.

- [x] Add Disko to the flake and define one shared UEFI layout in `nixconfig/modules/disk.nix` with a 1 GiB EFI partition and LUKS2-encrypted ext4 root.
- [x] Keep the stable disk ID in each host's generated `disk.nix`. Update host imports and flake discovery to require both generated files.
- [x] Update `just bootstrap-hardware` to use `--no-filesystems` so Disko owns mounts and encryption settings.
- [x] Use zram as the only swap on both hosts. Neither requires hibernation.
- [x] Test a manual install on a blank virtual disk. Verify passphrase unlock, login, mounts and a successful rebuild after reboot. Record the working steps in the README.

#### Phase 2 — Automate local installation

Completed the local installation workflow in a two-disk UEFI VM with a minimal host. Both desktop configurations evaluated successfully. After adding piped startup and changing the checkout path, we tested both launch methods through host selection using a local repository.

- [x] Write one `nixconfig/install.sh` that runs from the minimal ISO without devenv or Just. Check prerequisites and network access.
- [x] Discover host templates before hardware files exist. Offer eligible disks by model, size and stable ID. Exclude the installer and mounted disks.
- [x] Generate both host files, make them visible to the flake and evaluate the selected host and build Disko before formatting. Build the full system on the target disk.
- [x] Show the host and disk summary. Require explicit erase confirmation and abort safely on cancellation or errors.
- [x] Run Disko and `nixos-install`, prompt interactively for encryption and account credentials, and preserve the checkout on the installed system. Keep credentials out of Git and logs.
- [x] Repeat the VM test end to end, including cancellation and a second virtual disk that must remain untouched. Document the USB workflow.

##### After publishing to main

- [x] Run the README's GitHub one-liner from a fresh minimal ISO in a disposable VM. Complete installation, reboot and verify that `piotr` owns the original standalone checkout with both generated files and the correct Git origin.

#### Other

- [x] Add helper commands in the justfile to clean older generations of nix?
- [x] Configure [Distrobox](https://distrobox.it/) with rootless Podman for Linux shells.
- [x] Enable virt-manager and libvirt for testing Linux VMs such as Kali Linux or Parrot OS.
- [x] Decide whether to use COSMIC on all hosts.
  - [x] Configure cosmic in dotfiles
- [x] Try [Noctalia](https://docs.noctalia.dev/) w/ umbriel, greeter, and luciole
- [x] Implement improvements to firefox
  - [x] [How to declutter and harden firefox](https://www.youtube.com/watch?v=9eOhL9SzqgI)
    - [x] [how-to-harden-firefox](https://github.com/sunknudsen/guides/tree/main/how-to-harden-firefox)
      - [x] I don't know if I want to close all history, then if I log into firefox and re-open, I have to keep logging in
  - [x] Incorporate [filterlists](https://github.com/yokoffing/filterlists#guidelines) to ublock orgin
  - [x] [betterfox](https://github.com/yokoffing/Betterfox) -> just use `user.js`
    - [x] Use bitwarden for password management
    - [x] [Common Overrides](https://github.com/yokoffing/Betterfox/wiki/Common-Overrides)
    - [x] [Optional Hardening](https://github.com/yokoffing/Betterfox/wiki/Optional-Hardening)
- [x] Webapps
  - [x] Is it possible to use firefox for the webapps, or do I have to use chrome? -> Firefox doesn't support webapps on linux at the moment
- [x] Use one initial passphrase for LUKS and the piotr account, with Plymouth and automatic desktop login.
- [x] Switch hosts to rootless Podman.
- [x] Review security and configuration of the printer.
- [x] Add additional extensions to firefox and google chrome (if there is an equivalent)
  - [x] https://addons.mozilla.org/en-US/firefox/addon/downthemall/
  - [x] https://addons.mozilla.org/en-US/firefox/addon/enhancer-for-youtube/
  - [x] https://addons.mozilla.org/en-US/firefox/addon/onetab/
  - [x] https://addons.mozilla.org/en-US/firefox/addon/darkreader/
  - [x] https://addons.mozilla.org/en-US/firefox/addon/tabliss/
  - [x] https://addons.mozilla.org/en-US/firefox/addon/vimium-ff/

### Dotfiles

- [x] Umbriel
  - [x] When only one app open, default to full-screen
  - [x] alt+tab should cycle through recently used apps
- [x] Add shortcuts to unstage, commit with a message, and commit tracked changes
- [x] Set fish shell as default in Ghostty Terminal
- [x] Setup bootstrap.sh
- [x] Add scripts to setup ssh keys
- [x] Add git configuration
- [x] Create the home directory layout during bootstrap
- [x] Add an optional task to switch the checkout's GitHub origin to SSH
- [x] Generate missing SSH keys during bootstrap and keep the standalone task
- [x] Add a pinned Nix contributor environment
- [x] Seed local Codex preferences from a template
- [x] Add fish shell configuration
- [x] Add packages to mise for non-nixos configurations (such as ubuntu)
  - [x] jq
  - [x] ripgrep
  - [x] neovim
  - [x] bat
  - [x] bubblewrap
  - [x] claude code
  - [x] codex
  - [x] delta
  - [x] direnv
  - [x] eza
  - [x] fd
  - [x] fzf
  - [x] gawk
  - [x] gcc
  - [x] github cli
  - [x] herdr cli
  - [x] jujutsu
  - [x] just
  - [x] opencode cli
  - [x] pi coding agent
  - [x] starship terminal prompt
  - [x] tmux
  - [x] tree-sitter
  - [x] vim
  - [x] zoxide
- [x] Add nerd fonts for non-nixos system
  - [x] Caskaydia Code
  - [x] Caskaydia Mono
  - [x] JetBrains Mono
  - [x] Symbols Only
- [x] Review the old Stow justfile and document how to run setup tasks from devenv
- [x] Use Catppuccin Mocha for fzf
- [x] [fzf combos](https://www.youtube.com/watch?v=L11kfdAtj3I)
- [x] Symlink catppuccin light and dark background image
- [x] Review aliases from old dotfiles
  - [x] Use Bat for interactive `cat` and `less`
  - [x] Add AI shortcuts for Codex, Claude, and OpenCode
