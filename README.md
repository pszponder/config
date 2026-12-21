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

## Where to make changes

| Change | Owner | First check |
| --- | --- | --- |
| Packages, services, disks or a host | [NixOS profiles and modules](nixconfig/docs/architecture.md) | `just nix preview` |
| User links, templates or tools on Linux | [mise layers](dotfiles/docs/mise-configuration.md) | `just dots diff` |
| Shell startup or personal commands | [Shell and command guide](dotfiles/docs/machine-configuration.md) | `just check-dots` |
| Checkout tools and Git hooks | [devenv.nix](devenv.nix) and [hook setup](docs/git-hooks.md) | `devenv shell` |

Keep Just recipes as short command entry points. Put declarative installation in mise and prerequisite checks, conflict handling and migration in [bootstrap.sh](dotfiles/bootstrap.sh). On NixOS the system provides packages. Other Linux machines use the Linux mise layer. Machine role and desktop selection are independent of that choice.

## Checking a change

From the development shell, run `just check` for portable formatting and lint checks plus NixOS validation. After changing profile selection or links, also run `just test-profiles` with mise on PATH. It copies the dotfiles tree and runs offline with temporary homes. Neither command activates a system configuration.

Follow the [hook configuration](devenv.nix) for formatting. Use shfmt with Bash syntax and tabs for shared scripts, fish_indent for Fish, nixfmt for Nix and Oxfmt for Markdown, JSON, YAML and plain TOML. Keep template directives intact and leave generated lockfiles to their owning tools. Document prerequisites at the top of new scripts and explain any unusual fallback or compatibility constraint where it occurs.
