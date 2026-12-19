# Repository Git hooks

### Betterleaks Git hooks

The hooks scan staged changes before commits and history before pushes. Use the setup command for your development environment.

#### Nix with devenv

From the repository root, start the development shell.

```sh
devenv shell
```

Entering the shell installs both Git hooks and provides Betterleaks through Nix. See [the README](../README.md#development-setup) for the development setup.

If you previously installed the standalone hooks, remove their symlinks before starting devenv. If devenv already installed its hooks, prek may have preserved the standalone symlinks as `pre-commit.legacy` and `pre-push.legacy`. Remove those symlinks if they point to this repository's `dotfiles/scripts/check-betterleaks.sh`.

#### Standalone hooks with mise

```sh
mise run setup-git-hooks
```

If you’re setting up the hooks before installing the rest of the Linux profile’s tools, use:

```sh
mise run --skip-tools setup-git-hooks
```

If `devenv` is on your PATH, the task exits early and directs you to `devenv shell`. Otherwise it installs Betterleaks through mise and adds the standalone hooks. It stops if either hook belongs to another installer or Git uses a custom `core.hooksPath`. To disable the standalone hooks, remove the `pre-commit` and `pre-push` symlinks created by the task from the directory reported at setup.

#### Manual scans

Betterleaks is available in the devenv shell and through the mise Linux profile. To scan the history of a Git checkout, run this from its root:

```sh
betterleaks git --redact .
```
