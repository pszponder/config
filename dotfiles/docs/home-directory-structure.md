# Home directory layout

Bootstrap creates `~/repos/github`, `~/resources`, and `~/scratch`. To recreate just those directories, run `mise run bootstrap-dirs` from the checkout. Existing contents stay in place.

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
