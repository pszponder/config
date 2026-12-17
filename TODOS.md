# NixOS setup roadmap

## Phase 1 — Prove the storage layout in a disposable VM

Verified in a disposable UEFI VM using the minimal ISO, the shared disk module and the piotr account. Both desktop configurations were evaluated separately.

- [x] Add Disko to the flake and define one shared UEFI layout in `modules/disk.nix` with a 1 GiB EFI partition and LUKS2-encrypted ext4 root.
- [x] Keep the stable disk ID in each host's generated `disk.nix`. Update host imports and flake discovery to require both generated files.
- [x] Update `just bootstrap-hardware` to use `--no-filesystems` so Disko owns mounts and encryption settings.
- [x] Use zram as the only swap on both hosts. Neither requires hibernation.
- [x] Test a manual install on a blank virtual disk. Verify passphrase unlock, login, mounts and a successful rebuild after reboot. Record the working steps in the README.

## Phase 2 — Automate local installation

Completed the local installation workflow in a two-disk UEFI VM with a minimal host. Both desktop configurations evaluated successfully. After adding piped startup and changing the checkout path, we tested both launch methods through host selection using a local repository.

- [x] Write one `install.sh` that runs from the minimal ISO without devenv or Just. Check prerequisites and network access.
- [x] Discover host templates before hardware files exist. Offer eligible disks by model, size and stable ID. Exclude the installer and mounted disks.
- [x] Generate both host files, make them visible to the flake and evaluate the selected host and build Disko before formatting. Build the full system on the target disk.
- [x] Show the host and disk summary. Require explicit erase confirmation and abort safely on cancellation or errors.
- [x] Run Disko and `nixos-install`, prompt interactively for encryption and account credentials, and preserve the checkout on the installed system. Keep credentials out of Git and logs.
- [x] Repeat the VM test end to end, including cancellation and a second virtual disk that must remain untouched. Document the USB workflow.

### After publishing to main

- [ ] Run the README's GitHub one-liner from a fresh minimal ISO in a disposable VM. Complete installation, reboot and verify that `piotr` owns `~/repos/github/pszponder/nixconfig` with both generated files and the correct Git origin.

## Phase 3 — Bootstrap the personal environment

- [ ] Add an optional `just bootstrap` for the regular user after first login.
- [ ] Clone `pszponder/dotfiles` and apply with mise (per the `install.sh` script). Verify repeat runs preserve local changes.
- [ ] Keep SSH and GitHub authentication separate from installation.

## Phase 4 — Revisit if needed

- [ ] Evaluate nixos-anywhere if remote installations become common.
- [ ] Consider a custom ISO if preparing the standard live environment remains cumbersome.
- [ ] Revisit TPM-based unlocking if interactive reboots become inconvenient.

## Other

- [ ] Firefox
    - [ ] Enable re-opening previous tabs
    - [ ] Enable vertical tabs
    - [ ] Remove shortcuts and widgets from new tab pane
    - [ ] Extensions are not installed
- [ ] Determine best helium and zen browser 3rd-party flakes
    - [ ] Do I need these or can I use firefox as my main browser?
    - [ ] Use ai to review 3rd-party flakes for security concerns before using
    - [ ] Can I customize firefox layout using CSS to make it more minimal (ex. a toggle to auto-hide the url / top bar)
- [ ] Manage light and dark modes across desktops and GTK applications, including virt-manager.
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

## Inspiration

Review below repos and grab / copy features to incorporate into my configuration
- [ ] [butterrepo](https://justaguy.dev/drew/butterrepo) -> Part of [Butterbian](https://butterbian.org/)
- [ ] [Omarchy](https://github.com/omacom/omarchy)
- [ ] [TheBlackDon - donnix](https://github.com/theblack-don/donnix)
