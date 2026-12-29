# Neovim cheat sheet

These shortcuts are for this repo’s LazyVim setup. Press `Esc` to return to Normal mode, then type the keys in sequence. `Space` is the leader key. For commands that start with `:`, press `Enter` to run them.

## Open files and switch buffers

| Action | Keys or command |
| --- | --- |
| Find a file in the project | `Space f f`, type part of the filename, then press `Enter` |
| Open a file by path | `:e path/to/file` |
| Open multiple files | Run `nvim file1 file2 file3` from the shell, or `:args file1 file2 file3` inside Neovim |
| Toggle the project file explorer | `Space e` |
| Open a file from the explorer | Highlight it, then press `Enter` |
| Pick an open buffer | `Space f b` |
| Switch to the previous or next buffer | `Shift+h` or `Shift+l` |
| Switch back to the last buffer | `Ctrl+^` |
| Close the current buffer | `Space b d` |

The file labels along the top are usually buffers. A Neovim tab page can hold one window or several splits.

## Splits and tab pages

| Action | Keys or command |
| --- | --- |
| Split the window below or to the right | `Space -` or `Space \|` |
| Focus a split | `Ctrl+h`, `Ctrl+j`, `Ctrl+k`, or `Ctrl+l` |
| Close the current split | `Space w d`, `Ctrl+w` then `c`, or `:close` |
| Open a file in a new tab page | `:tabedit path/to/file` |
| Switch to the next or previous tab page | `gt` or `gT` |
| Close the current tab page | `:tabclose` |

## Terminals

| Action | Keys or command |
| --- | --- |
| Open, focus, or hide the bottom terminal | `Ctrl+,` |
| Open, focus, or hide the floating terminal | `Ctrl+/` |
| Leave Terminal mode | `Ctrl+\` then `Ctrl+n` |
| End the shell session | Type `exit` at the shell prompt |

Both shortcuts work in Normal and Terminal mode. Press the same shortcut while its terminal is focused to hide it and keep the shell running. Each terminal has its own shell session.

## Search

| Action | Keys or command |
| --- | --- |
| Search forward or backward in the current file | Type `/text` or `?text` and press `Enter` |
| Jump to the next match or reverse direction | `n` or `N` |
| Search for the word under the cursor | `*` forward or `#` backward |
| Clear search highlighting | `Esc` in Normal mode or `:nohlsearch` |
| Search file contents across the project | `Space s g`, type your search, then press `Enter` on a result |
| Search by filename | `Space f f` |
| Replace across the current file with confirmation | `:%s/old/new/gc` |

## Edit, save, and quit

| Action | Keys or command |
| --- | --- |
| Start typing or return to Normal mode | `i` or `Esc` |
| Move left, down, up, or right | `h`, `j`, `k`, or `l` |
| Jump to the first or last line | `gg` or `G` |
| Scroll the cursor line to the top, center, or bottom | `zt`, `zz`, or `zb` |
| Copy, cut, or paste a line | `yy`, `dd`, or `p` |
| Undo or redo | `u` or `Ctrl+r` |
| Save the current file or all files | `:w` or `:wa` |
| Close the current window | `:q` |
| Quit Neovim | `Space q q` or `:qa`. Unsaved changes can block quitting. |
| Save all files and quit | `:wqa` |
| Quit and discard unsaved changes | `:qa!` |

Press `Space` and pause to see available leader shortcuts.
