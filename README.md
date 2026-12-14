# dotfiles

Zsh, Git and Vim settings for macOS and Linux. No package installs or sudo.

```sh
curl -fsSL https://raw.githubusercontent.com/Goooyi/dotfiles/main/bootstrap.sh | sh
```

For agent instructions and skills only:

```sh
curl -fsSL https://raw.githubusercontent.com/Goooyi/dotfiles/main/bootstrap.sh | sh -s -- codex claude
```

Keep `~/dotfiles` in place: installed files link to it. The bootstrap uses
Git if available, otherwise `curl` and `tar`. Reruns reuse the local copy.

From `~/dotfiles`:

- `./install.sh --dry-run` previews changes. Conflicts stop installation.
- `./install.sh --backup` moves conflicting files aside before linking.
- `./install.sh git vim` selects components: `zsh`, `git`, `vim`, `codex`, `claude`.
- `git pull --ff-only` updates a Git checkout.
- `sh tests/smoke.sh` tests in disposable homes.

Keep personal settings in `~/.zshrc.local`, `~/.gitconfig` and `~/.vimrc.local`.
