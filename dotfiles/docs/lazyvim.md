# LazyVim cheat sheet

These shortcuts are for this repo’s LazyVim setup. Press `Esc` to return to Normal mode, then type the keys in sequence. `Space` is the leader key. For commands that start with `:`, press `Enter` to run them.

## Navigation

The file tabs across the top in LazyVim represent buffers. Each split (pane) is a window that displays a buffer, and a Neovim tab page can contain one or more windows.

| Action | Keys |
| --- | --- |
| Switch to the previous buffer | `Shift+h` |
| Switch to the next buffer | `Shift+l` |
| Switch back to the last buffer | `Ctrl+^` |
| Focus the pane to the left | `Ctrl+h` |
| Focus the pane below | `Ctrl+j` |
| Focus the pane above | `Ctrl+k` |
| Focus the pane to the right | `Ctrl+l` |

## Quickly navigate multiple buffers

| When you want to… | Keys |
| --- | --- |
| Move to a nearby buffer in the top bar | `Shift+h` or `Shift+l` |
| Toggle between two buffers | `Ctrl+^` |
| Find a buffer you already have open | `Space ,`, then type part of its name |
| Find a project file by name | `Space Space` |
| Jump to a function or other symbol in the current buffer | `Space s s` |
| Close a buffer you’re done with | `Space b d` |

In Normal mode, `Ctrl+o` goes back to an older cursor location in the current window’s jump list. `Ctrl+i` goes forward to a newer location after you’ve gone back. An entry can point to another line in the same buffer or to a different file. Each split has its own jump list, and `:jumps` shows the list for the focused split.

For example, press `gd` on a function call to open its definition. Press `Ctrl+o` to return to the call site, then `Ctrl+i` to revisit the definition. Repeat either shortcut to step through more entries.

[LazyVim buffer navigation tips](https://www.lazyvim.org/configuration/tips#navigating-around-multiple-buffers) · [Neovim jump-list reference](https://neovim.io/doc/user/motion/#jumplist)

## Open files and manage buffers

| Action | Keys or command |
| --- | --- |
| Find a file in the project | `Space f f`, type part of the filename, then press `Enter` |
| Open a file by path | `:e path/to/file` |
| Open multiple files | Run `nvim file1 file2 file3` from the shell, or `:args file1 file2 file3` inside Neovim |
| Toggle the project file explorer | `Space e` |
| Toggle hidden files such as `.gitignore` | `Shift+h` while the explorer is focused |
| Toggle files ignored by Git | `Shift+i` while the explorer is focused |
| Open a file from the explorer | Highlight it, then press `Enter` |
| Pick an open buffer | `Space f b` |
| Close the current buffer | `Space b d` |

## Splits and tab pages

To keep a reference file visible while you edit, press `Space f f`, highlight the file, and use one of the picker shortcuts below.

| Action | Keys or command |
| --- | --- |
| Split the current file horizontally (stacked) | `Space -` or `Ctrl+w` then `s` |
| Split the current file vertically (side by side) | `Space \|` or `Ctrl+w` then `v` |
| Open a different file in a horizontal split | `Ctrl+s` in the picker, or `:sp path/to/file` (`:split`) |
| Open a different file in a vertical split | `Ctrl+v` in the picker, or `:vs path/to/file` (`:vsplit`) |
| Cycle through the panes | `Ctrl+w` then `w` |
| Close the current split | `Space w d`, `Ctrl+w` then `c`, or `:close` |
| Open a file in a new tab page | `:tabedit path/to/file` |
| Switch to the next or previous tab page | `gt` or `gT` |
| Close the current tab page | `:tabclose` |

Press `Tab` to complete a path in a split command. On a US keyboard, type `|` with `Shift+\`.

## Terminals

| Action                                     | Keys or command                 |
| ------------------------------------------ | ------------------------------- |
| Open, focus, or hide the bottom terminal   | `Ctrl+,`                        |
| Open, focus, or hide the floating terminal | `Ctrl+/`                        |
| Leave Terminal mode                        | `Ctrl+\` then `Ctrl+n`          |
| End the shell session                      | Type `exit` at the shell prompt |

Both shortcuts work in Normal and Terminal mode. Press the same shortcut while its terminal is focused to hide it and keep the shell running. Each terminal has its own shell session.

## AI coding with Sidekick

Press `Space a s` and select Codex to open it inside Neovim. The picker lists supported CLI tools available on Neovim's `PATH`. Each CLI uses its own sign-in.

| Action | Keys |
| --- | --- |
| Select an installed AI CLI | `Space a s` |
| Open or reopen the AI terminal from the editor | `Space a a` |
| Hide the AI terminal while it has focus | `Ctrl+.` |
| Send the current file as context | `Space a f` |
| Send the highlighted code as context | `Space a v` in Visual mode |
| Pick a prompt template | `Space a p` |

If `Ctrl+.` doesn’t register, press `Ctrl+q` to enter Normal mode, then `q` to hide the window. Hiding the terminal keeps the CLI running while Neovim is open. Copilot Next Edit Suggestions are disabled in this setup.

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

## Navigate code

Put the cursor on a symbol before using a jump or reference shortcut. These shortcuts depend on an attached language server and the features it supports.

| Action                                         | Keys                       |
| ---------------------------------------------- | -------------------------- |
| Go to the definition                           | `gd`                       |
| Find references                                | `gr`                       |
| Go to an implementation                        | `gI`                       |
| Go to the type definition                      | `gy`                       |
| Go to the declaration                          | `gD`                       |
| Show documentation for the symbol              | `K`                        |
| Show the function signature                    | `gK`                       |
| Find a symbol in the current file or workspace | `Space s s` or `Space s S` |

See [quick buffer navigation](#quickly-navigate-multiple-buffers) for how to return from a definition and revisit it.

## Review Git changes

Press `Space g s` to see changed files in the current worktree. Highlight a file to preview its diff, then press `Enter` to open it and read the surrounding code.

| Action                                                      | Keys          |
| ----------------------------------------------------------- | ------------- |
| List changed files and preview their diffs                  | `Space g s`   |
| Jump to the previous or next hunk in the current file       | `[h` or `]h`  |
| Preview the hunk under the cursor inline                    | `Space g h p` |
| Open a side-by-side diff for the current file               | `Space g h d` |
| Browse staged and unstaged changes in Lazygit, if installed | `Space g g`   |

## Refactor and fix issues

| Action                                                       | Keys                       |
| ------------------------------------------------------------ | -------------------------- |
| Rename a symbol and update its references                    | `Space c r`                |
| Show available code actions                                  | `Space c a`                |
| Format the current buffer or Visual selection                | `Space c f`                |
| Show diagnostics for the current line                        | `Space c d`                |
| Jump to the previous or next diagnostic                      | `[d` or `]d`               |
| List diagnostics across the project or in the current buffer | `Space s d` or `Space s D` |

## Edit, save, and quit

| Action | Keys or command |
| --- | --- |
| Start typing or return to Normal mode | `i` or `Esc` |
| Move left, down, up, or right | `h`, `j`, `k`, or `l` |
| Jump to the first or last line | `gg` or `G` |
| Scroll the cursor line to the top, center, or bottom | `zt`, `zz`, or `zb` |
| Copy, cut, or paste a line | `yy`, `dd`, or `p` |
| Select text or whole lines in Visual mode | `v` or `V` |
| Change the word under the cursor | `ciw`, then type the replacement |
| Toggle a comment | `gcc` for the current line or `gc` on a Visual selection |
| Repeat the last change | `.` |
| Undo or redo | `u` or `Ctrl+r` |
| Save the current file or all files | `:w` or `:wa` |
| Close the current window | `:q` |
| Quit Neovim | `Space q q` or `:qa`. Unsaved changes can block quitting. |
| Save all files and quit | `:wqa` |
| Quit and discard unsaved changes | `:qa!` |

Press `Space` and pause to see available leader shortcuts.
