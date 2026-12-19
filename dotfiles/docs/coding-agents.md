# Coding agent configuration

## Codex

Mise renders the Codex config when the destination file is missing. Edit `~/.codex/config.toml` (or `$CODEX_HOME/config.toml`) for the current machine. Edit [the template](../dots/codex/config.toml.tera) to change defaults for new installations.

## Claude Code status line

`mise dot apply` links [the status-line script](../dots/.claude/statusline-command.sh) into `~/.claude/` and merges [the statusLine entry](../dots/.claude/settings.json) into `~/.claude/settings.json`, preserving other settings. Start a new Claude Code session to see it.

The first row shows the model, effort, Git branch or detached commit, and current directory. The second shows a context bar, 5-hour and 7-day usage, and the session ID. The bar is green below 30%, yellow at 30–39%, and red from 40%. Effort and usage appear when Claude Code supplies them. The script requires Bash and jq, which the Linux profile already provides or installs. [Claude Code status line documentation](https://code.claude.com/docs/en/statusline)
