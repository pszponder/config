# Workstation configuration

See the [shared backlog](TODOS.md) for open tasks and completed work.

[dotfiles](dotfiles/README.md) manages user settings and tools with mise, including on machines without NixOS. [nixconfig](nixconfig/README.md) manages the NixOS hosts and their shared flake.

Use `~/repos/github/pszponder/config` as the checkout path. Start `devenv shell` here for shared tools and Git hooks. Run `just` to list shortcuts or `cd nixconfig && just` for all system tasks.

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

From the root, run `just check` and preview activation with `cd nixconfig && just preview`. Use `just rebuild` from the root to switch or `just boot` to activate on the next boot. Both default to the local hostname.

Keep secrets outside the checkout. Nix can copy tracked files from both directories into the store.
