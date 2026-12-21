# Workstation configuration

See the [shared backlog](TODOS.md) for open tasks and completed work.

[dotfiles](dotfiles/README.md) manages user settings and tools with mise, including on machines without NixOS. [nixconfig](nixconfig/README.md) manages the NixOS hosts and their shared flake.

Use `~/repos/github/pszponder/config` as the checkout path. Start `devenv shell` here for shared tools and Git hooks. Run `just` for all commands, `just dots` for dotfile tasks, or `just nix` for NixOS tasks. From the root, use `just dots status`, `just dots diff`, and `just dots apply` to review and apply user settings. Dotfile tasks require a trusted mise configuration.

## Install from the minimal NixOS USB

Boot in UEFI mode, connect to the network and [identify the target drive](nixconfig/docs/install.md#3-identify-the-drive-before-starting). **Confirming erasure deletes every partition on that drive.** For a new hostname, [commit a host template](nixconfig/docs/adding-a-host.md) before cloning.

```sh
sudo -i
git clone --branch main https://github.com/pszponder/config.git
cd config
bash setup.sh install
```

Choose the host and disk, verify the serial number and follow the prompts. After installation succeeds, run `sudo poweroff`, remove the USB and boot from disk. Reconnect to the network and run the second stage as `piotr` from the saved checkout.

```sh
cd ~/repos/github/pszponder/config
bash setup.sh dots
```

See the [installation guide](nixconfig/docs/install.md) and [first boot checks](nixconfig/docs/first-boot.md) for details.

## Repository commands

Preview a new machine with `just dots bootstrap --dry-run`, then run `just dots bootstrap` for full setup. To run one step, use `just dots bootstrap dirs`, `just dots bootstrap ssh`, or `just dots bootstrap nerdfonts`. New hosts default to CLI only. See [machine profiles](dotfiles/README.md#choose-a-profile) for desktop setup and Nerd Fonts.

Run `just remote-ssh` from the root to switch the GitHub origin to SSH after configuring your key. For standalone [Git hooks](docs/git-hooks.md), run `just setup-git-hooks`.

## Moving from separate checkouts

Keep the old checkouts until you have verified your links. From this directory, review the new mise configuration and preview changes.

```sh
cd dotfiles
mise trust
mise dot diff
mise dot status
```

Back up local edits and resolve conflicting links before running `mise dot apply`. Check `mise dot status` again. For a new machine, use [bootstrap](dotfiles/README.md) instead.

## System changes

From the root, run `just check` and preview activation with `just nix preview`. Use `just nix switch` to activate immediately or `just nix boot` to activate on the next boot. Both default to the local hostname.

Keep secrets outside the checkout. Nix can copy tracked files from both directories into the store.
