# Review diffs with Hunk

In Bash, Zsh and Fish, `gd` opens `hunk diff` when Hunk is on your PATH at shell startup. If Hunk is unavailable, `gd` uses DiffBandit when installed and `git diff` otherwise.

## What to open

| Goal | Command |
| --- | --- |
| Review current changes, including untracked files | `gd` |
| Refresh the review as files change | `hunk diff --watch` |
| Review only staged changes | `git diff --cached --no-color \| hunk patch -` |
| Review the latest commit | `hunk show` |
| Browse commits and inspect their diffs | `hunk log` |

## Review at the keyboard

| Key | Action |
| --- | --- |
| `0` / `1` / `2` | Automatic / unified / side-by-side layout |
| `w` | Toggle line wrapping |
| `s` | Show or hide the changed-file sidebar |
| `j` / `k` | Move down / up a line |
| `]` / `[` | Jump to the next / previous hunk |
| `g` / `G` | Jump to the start / end of the review |
| `/`, then `n` / `N` | Search diff content, then move between matches |
| `e` | Open the selected file in your editor |
| `?` | Show all shortcuts |

In a narrow pane, press `1` for unified view, then use `w` to enable wrapping and `s` to hide the sidebar as needed. To start every review in unified view with wrapping enabled, add these top-level settings to `~/.config/hunk/config.toml`.

```toml
mode = "unified"
wrap_lines = true
```

[Hunk keyboard reference](https://hunk.dev/docs/start/keyboard-and-mouse/) · [Hunk configuration guide](https://hunk.dev/docs/configure/configuration/)
