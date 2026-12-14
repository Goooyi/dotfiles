# dotfiles

Zsh, Git and Vim for macOS and Linux. Git holds the portable settings,
Homebrew Bundle installs Mac packages, and mise runs the same tasks on either
OS. The installer itself is a small `sh` script: no downloads, sudo, package
manager, or change of login shell.

## Start here

```sh
git clone https://github.com/Goooyi/dotfiles.git "$HOME/dotfiles"
cd "$HOME/dotfiles"
./install.sh --dry-run
./install.sh
```

Keep the checkout in place: most files are symlinks. A conflicting file or
symlink stops the plan before installation. To **replace** it, first inspect
`./install.sh --dry-run --backup`, then run `./install.sh --backup`. Backups
sit next to the originals as `*.pre-dotfiles-<UTC timestamp>-<pid>`. Real
directories are never moved. To undo a replacement, remove the new symlink
and rename its backup back. Review changes before pulling: linked files
update directly. Rerun the installer for new links.

### Mac with Homebrew

```sh
brew bundle install --no-upgrade     # Git, Vim, mise; macOS ships Zsh
mise trust ./mise.toml               # after reviewing the tasks
mise run plan
mise run bootstrap                   # same as ./install.sh
mise run test
```

Use `mise run bootstrap -- --backup` if you have reviewed the conflicts.
The Brewfile is a short list of direct requirements, not an export of the
whole machine. Project runtimes belong in each project's own `mise.toml`.

### Linux, dev containers and Firecracker guests

Use the distro's Git, Zsh and Vim when needed. For an ephemeral guest, build
them into the image rather than installing at startup. A checkout copied or
mounted at a stable path works offline with `sh` and basic utilities, even
without Git. Run as the target user with a writable `HOME`:

```sh
sh /opt/dotfiles/install.sh git vim        # Bash-first guest
sh /opt/dotfiles/install.sh codex claude   # agent instructions/skills only
```

VS Code Dev Containers can use `install.sh` as `dotfiles.installCommand`.
`DOTFILES_SKIP_ZSH=1` skips the shell when running the default install.

**Skip Linuxbrew for small VMs.** Its [bootstrap requirements](https://docs.brew.sh/Homebrew-on-Linux)
include a C compiler and development tools. If the project needs versioned
tools, bake a [pinned static mise binary](https://mise.jdx.dev/mise-cookbook/docker.html)
and its tool cache into the image. Match the guest architecture and include
CA certificates and any libraries the tools need. Use `mise exec -- <command>`
in non-interactive jobs; they don't read `.zshrc`.

For a one-off connected Linux account, the [official installer](https://mise.jdx.dev/installing-mise.html)
installs to `~/.local/bin` without root. Download and inspect the script before
running it; set `MISE_VERSION` to a reviewed release. Don't fetch a moving
installer on every VM boot.

## Components

`./install.sh` defaults to `core` (`zsh git vim`). Select any combination,
e.g. `./install.sh core codex` or `mise run bootstrap git vim`. The default
config directory is `~/.config`; `XDG_CONFIG_HOME` is respected.

- **Zsh**: `~/.zshrc` and `~/.config/zsh/prompt.zsh`. Native completion,
  prefix history search and a two-line prompt with Git status and duration.
  Starship takes precedence if installed. The native prompt looks best with
  UTF-8 and a Nerd Font on the terminal host. Put private paths, aliases and
  optional plugins in `~/.zshrc.local`.
- **Git**: `~/.config/git/config` includes the linked `git/dotfiles` defaults.
  The include file and initial ignore list are local copies, so global writes
  don't go into this repository. Existing ignore files and `~/.gitconfig`
  stay local. If you already have an XDG Git config, add the two lines from
  `git/include` to it and rerun instead of replacing it. Keep your name,
  email, signing settings and credentials out of the checkout.
- **Vim**: `~/.vimrc` uses built-in netrw, completion and terminal support.
  Space-n toggles netrw; Space-e returns to the editor. OSC 52 clipboard
  forwarding needs `base64` and a compatible terminal. No plugin installs.
  Machine-specific settings go in `~/.vimrc.local`.
- **Codex / Claude Code** (opt-in): `agents/CodeAgent/AGENTS.md` is the
  shared source; `CLAUDE.md` points to it. `codex` links `~/.codex/AGENTS.md`
  and individual skills under `~/.agents/skills/`. `claude` links
  `~/.claude/CLAUDE.md` and individual skills under `~/.claude/skills/`.
  `CODEX_HOME` and `CLAUDE_CONFIG_DIR` override the respective config roots.
  Add public skills as `agents/CodeAgent/skills/<name>/SKILL.md`. No agent
  binaries, credentials or session data are installed.

The existing Rio, tmux, Starship and Neovim configs are available for manual
use, not linked or installed by default.

## Verify

Run `sh tests/smoke.sh` from the repository root. It uses disposable homes
and exercises conflicts, backups, repeat installs, agent links and each
available program. With Zsh and Git installed it also runs the native prompt
regressions. CI runs the full checks on Linux and macOS.
