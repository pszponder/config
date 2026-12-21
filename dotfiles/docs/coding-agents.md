# Coding agent configuration

## Codex

Mise renders the Codex config when the destination file is missing. Edit `~/.codex/config.toml` (or `$CODEX_HOME/config.toml`) for the current machine. Edit [the template](../dots/codex/config.toml.tera) to change defaults for new installations.

## Claude Code status line

`mise dot apply` links [the status-line script](../dots/claude/statusline-command.sh) into `~/.claude/` and merges [the statusLine entry](../dots/claude/settings.json) into `~/.claude/settings.json`, preserving other settings.

The script requires Bash and jq. Restart Claude Code after applying changes.

| Row | Contents                                                             |
| --- | -------------------------------------------------------------------- |
| 1   | Model, optional effort, Git branch or detached commit, and directory |
| 2   | Context bar, available 5-hour and 7-day usage, and session ID        |

The context bar turns yellow at 30% and red at 40%. See the [Claude Code status line documentation](https://code.claude.com/docs/en/statusline).
