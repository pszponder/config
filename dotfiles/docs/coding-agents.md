# Coding agent configuration

## Shell shortcuts

Bash, Zsh and Fish share the aliases in [aliases](../dots/shell/aliases) and the helper functions in [functions.sh](../dots/shell/functions.sh), with Fish autoloaded equivalents in [fish/functions](../dots/fish/functions). They load in interactive shells only. `cc` shadows the system C compiler there; use `gcc`, `clang`, `\cc` or `command cc` for C work. Check flags against `claude --help`, `codex --help`, `opencode --help` and `pi --help` because agent CLIs change them.

### Claude Code

| Alias               | Expansion                                                        |
| ------------------- | ---------------------------------------------------------------- |
| `cc`, `cld`         | `claude`                                                         |
| `ccc`               | `claude --continue`                                              |
| `ccr`               | `claude --resume`                                                |
| `ccp`               | `claude -p`                                                      |
| `ccj`               | `claude -p --output-format json`                                 |
| `cco`, `ccs`, `cch` | `claude --model opus`, `sonnet`, `haiku`                         |
| `ccplan`            | `claude --permission-mode plan`                                  |
| `ccedit`            | `claude --permission-mode acceptEdits`                           |
| `ccyolo`            | `claude --dangerously-skip-permissions` (sandbox/container only) |
| `ccu`, `ccd`, `ccm` | `claude update`, `doctor`, `mcp`                                 |

| Function       | Behavior                                                                       |
| -------------- | ------------------------------------------------------------------------------ |
| `ccq <prompt>` | Ask a one-shot question (`git diff \| ccq "review this"`).                     |
| `ccrev`        | Pipe `git diff --staged` to `claude -p` for a bug, edge-case and style review. |
| `cccm`         | Generate a concise conventional commit message from staged changes.            |
| `ccerr`        | Ask for an explanation of piped output (`make 2>&1 \| ccerr`).                 |
| `ccw <name>`   | Create `../<name>` as a worktree on branch `<name>` and launch Claude there.   |

### Codex CLI

| Alias    | Expansion                                                                |
| -------- | ------------------------------------------------------------------------ |
| `cx`     | `codex`                                                                  |
| `cxe`    | `codex exec`                                                             |
| `cxr`    | `codex resume`                                                           |
| `cxm`    | `codex --model`                                                          |
| `cxd`    | `codex --profile deep-review`                                            |
| `cxf`    | `codex --profile fast`                                                   |
| `cxauto` | `codex -s workspace-write -a never`                                      |
| `cxyolo` | `codex --dangerously-bypass-approvals-and-sandbox` (containers/VMs only) |

`cxrev` pipes `git diff --staged` to `codex exec` for a bug and style review.

Profiles live in `~/.codex/<name>.config.toml` and contain only values that differ from the base config. Mise seeds [deep-review](../dots/codex/deep-review.config.toml.tera) (`xhigh` reasoning) and [fast](../dots/codex/fast.config.toml.tera) (`low` reasoning) when missing, leaving your base model unchanged; edit those files locally to add a model override. Model selection follows CLI flags, then profile, then project config, then user config. See [Codex model names](https://developers.openai.com/codex/models) for current identifiers.

### OpenCode

| Alias              | Expansion                    |
| ------------------ | ---------------------------- |
| `oc`               | `opencode`                   |
| `occ`              | `opencode --continue`        |
| `ocr`              | `opencode --session`         |
| `ocp`              | `opencode run`               |
| `ocj`              | `opencode run --format json` |
| `ocm`              | `opencode --model`           |
| `ocplan`           | `opencode --agent plan`      |
| `ocweb`, `ocserve` | `opencode web`, `serve`      |
| `ocu`, `ocmcp`     | `opencode upgrade`, `mcp`    |

`ocq`, `ocrev`, `occm`, `ocerr` and `ocw` mirror the Claude Code helpers using `opencode run` and `opencode`.

### Pi

`pi` is an explicit no-op alias that keeps the namespace visible. `pipr` avoids shadowing Python's `pip`.

| Alias        | Expansion                   |
| ------------ | --------------------------- |
| `pic`, `pir` | `pi --continue`, `--resume` |
| `pipr`       | `pi -p`                     |
| `pij`        | `pi -p --mode json`         |
| `pim`        | `pi --model`                |

`piq`, `pirev`, `picm`, `pierr` and `piw` mirror the Claude Code helpers using `pi -p` and `pi`.

### Multiple agents

`ask2 "<prompt>"` asks Claude Code and Codex CLI the same question. `askall "<prompt>"` adds OpenCode and Pi. Each tool's output is labeled.

## Codex

Mise renders the Codex config when the destination file is missing. Edit `~/.codex/config.toml` (or `$CODEX_HOME/config.toml`) for the current machine. Edit [the template](../dots/codex/config.toml.tera) to change defaults for new installations. Bootstrap and `mise dot apply` merge [the shared status line](../dots/codex/status-line.toml) into the active Codex config on every run, preserving other settings.

## Claude Code status line

`mise dot apply` links [the status-line script](../dots/claude/statusline-command.sh) into `~/.claude/` and merges [the statusLine entry](../dots/claude/settings.json) into `~/.claude/settings.json`, preserving other settings.

The script requires Bash and jq. Restart Claude Code after applying changes.

| Row | Contents                                                             |
| --- | -------------------------------------------------------------------- |
| 1   | Model, optional effort, Git branch or detached commit, and directory |
| 2   | Context bar, available 5-hour and 7-day usage, and session ID        |

The context bar turns yellow at 30% and red at 40%. See the [Claude Code status line documentation](https://code.claude.com/docs/en/statusline).
