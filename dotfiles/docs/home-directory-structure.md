# Home directory layout

Bootstrap creates `~/repos/github`, `~/resources`, and `~/scratch`. To run just the directory setup, run `mise run bootstrap-dirs` from the dotfiles checkout. Existing contents stay in place.

On the NixOS workstations, graphical login creates and registers standard XDG folders such as Documents, Downloads, Music, and Pictures. On other Linux desktops, the desktop session may already handle this. If the folders are missing, install `xdg-user-dirs` with the system package manager and run `xdg-user-dirs-update` as your regular user.

```text
~/
├── repos/
│   └── github/
│       └── <account>/<repository>/
├── resources/
│   ├── books/
│   ├── cheatsheets/
│   ├── courses/
│   ├── datasets/
│   └── notes/
└── scratch/
```

Create the account and resource subdirectories as needed. Keep experiments in `scratch` and move projects you want to keep into `repos`. Bootstrap never cleans up scratch files.

The [Git configuration](../dots/git/config) selects the personal GitHub SSH key for repositories under `~/repos/github/pszponder/`. See the [Git and SSH guide](git-ssh-setup.md) for other accounts.

Edit `[bootstrap.directories]` in the [shared profile](../dots/mise/config.toml) to change which directories bootstrap creates.
