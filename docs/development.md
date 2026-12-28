# Working on this repository

## Start a development shell

Run from the [repository root](../README.md#get-the-repository). Entering the shell installs [Git hooks](git-hooks.md) and loads the formatters and linters.

```sh
cd ~/repos/github/pszponder/config
devenv shell
```

On Linux outside NixOS, full dotfiles bootstrap installs Nix and devenv if missing and allows shell auto-activation. To run just this step, use the following command from the repository root and then open a new login shell.

```sh
bash dotfiles/scripts/bootstrap-devenv.sh
```

## Find the right file

| Change | Start here | Preview |
| --- | --- | --- |
| System packages, services or disks | [NixOS architecture](../nixconfig/docs/architecture.md) | `just nix preview` |
| User files and Linux tools | [mise profiles](../dotfiles/docs/mise-configuration.md) | `just dots diff` |
| Shell startup and commands | [Machine configuration](../dotfiles/docs/machine-configuration.md) | `just test-shells` |
| Development tools and hooks | [devenv.nix](../devenv.nix) | `devenv shell` |

List commands for each part of the repository.

```sh
just dots
just nix
```

Use Just for command entry points, mise for installation rules and [bootstrap.sh](../dotfiles/bootstrap.sh) for prerequisites, conflicts and migration.

## Check your work

```sh
git diff
just check
```

Before merging, run the [full suite](testing.md). Check container prerequisites first.

```sh
just test-ci
```

## Formatting

Run `just fmt` from the repository root to format both trees. Review `git diff` afterward.

| Files                               | Formatter                       |
| ----------------------------------- | ------------------------------- |
| Shared Bash scripts                 | shfmt with Bash syntax and tabs |
| Fish                                | fish_indent                     |
| Nix                                 | nixfmt                          |
| Markdown, JSON, YAML and plain TOML | Oxfmt                           |

Preserve template directives. Let the tools that own lockfiles regenerate them.

## Script conventions

Open each script with its purpose and prerequisites. Document helper inputs, outputs and side effects. Explain unusual flags and cleanup requirements.

Keep orchestration in a short `main`. Forward arguments without splitting them.

```bash
main() {
    check_prerequisites
    run_task "$@"
}

main "$@"
```

Keep prompts and destructive operations visible. An `EXIT` trap needs access to cleanup paths after `main` returns.

Sourced libraries expose named helpers. Use native entry points for shell startup files and plugins. Use Fish’s `--description` for autoloaded functions.
