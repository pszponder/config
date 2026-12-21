# Repository Git hooks

Betterleaks scans staged changes before commits and history before pushes. Choose one setup from the repository root.

## Development shell

```sh
devenv shell
```

This installs the hooks and supplies Betterleaks. If you previously used standalone hooks, [check their links](#switch-or-remove-hooks) first.

## Standalone hooks

Use this option when devenv is unavailable.

```sh
just setup-git-hooks
```

The [installer](../scripts/setup-git-hooks.sh) uses mise to install Betterleaks. It stops if devenv is available, another installer owns the hooks or Git uses a custom `core.hooksPath`.

## Switch or remove hooks

Inspect the Git hooks directory before removing any links.

```sh
ls -l "$(git rev-parse --git-path hooks)"
```

Remove only `pre-commit` and `pre-push` symlinks pointing to this repository’s [standalone hook](../scripts/check-betterleaks.sh) or its former location under `dotfiles/scripts/`. Check for copies with the `.legacy` suffix if prek has already run.

## Manual scans

```sh
betterleaks git --redact .
```
