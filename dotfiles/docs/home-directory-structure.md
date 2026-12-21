# Home directory layout

Bootstrap creates the top-level paths below and leaves existing contents intact. To repeat this step from the repository root, use the directory task.

```sh
just dots bootstrap dirs
```

NixOS graphical login also registers the standard XDG folders. On other desktops with missing folders, install `xdg-user-dirs` and run `xdg-user-dirs-update` as your regular user.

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
