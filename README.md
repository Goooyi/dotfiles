# dotfiles

Zsh, Git and Vim for macOS and Linux, with optional Zed and agent profiles.
The installer configures tools you already have. It needs no sudo, Homebrew or mise.

## Install

```sh
curl -fsSL https://raw.githubusercontent.com/Goooyi/dotfiles/main/bootstrap.sh | sh
```

This installs `core` (`zsh git vim`). The bootstrap clones into `~/dotfiles`
with Git or downloads a snapshot with `curl` and `tar`. Keep that directory:
most settings are symlinks. Reruns use the local copy without updating it.

From an existing checkout, `install.sh` works offline:

```sh
cd ~/dotfiles
./install.sh --dry-run          # preview core without changing any files
./install.sh git vim            # select only these components
./install.sh core zed           # include Zed on a workstation
```

Conflicts stop the install. Preview `./install.sh --dry-run --backup` before
using `./install.sh --backup`. Replaced files and symlinks are saved beside
the originals as `*.pre-dotfiles-<timestamp>-<pid>`. Real directories stay put.

## Agent instructions and skills

**The profile selects what to install. The clients select where it goes.**
For a fresh machine or VM, use either command without installing `core`:

```sh
# CodeAgent (default) for both Codex and Claude Code
curl -fsSL https://raw.githubusercontent.com/Goooyi/dotfiles/main/bootstrap.sh | sh -s -- codex claude

# ProductDesignAgent for Claude Code only
curl -fsSL https://raw.githubusercontent.com/Goooyi/dotfiles/main/bootstrap.sh | sh -s -- --profile ProductDesignAgent claude
```

`sh -s --` passes the remaining arguments to `install.sh`. From `~/dotfiles`,
`./install.sh codex` sets up CodeAgent for Codex alone. Alternatively, preview
and install the design profile for both clients:

```sh
./install.sh --dry-run --profile ProductDesignAgent codex claude
./install.sh --profile ProductDesignAgent codex claude
```

| Client | Global instructions | Skill links |
| --- | --- | --- |
| [Codex](https://developers.openai.com/codex/skills/) | `~/.codex/AGENTS.md` | `~/.agents/skills/<name>/` |
| [Claude Code](https://code.claude.com/docs/en/skills) | `~/.claude/CLAUDE.md` | `~/.claude/skills/<name>/` |

`CODEX_HOME` changes the Codex instructions directory, not `~/.agents/skills`.
`CLAUDE_CONFIG_DIR` changes both Claude paths. Neither client is installed by this script.

[CodeAgent](agents/CodeAgent/) currently provides coding instructions only.
[ProductDesignAgent](agents/ProductDesignAgent/) also includes the
[product-design-review](agents/ProductDesignAgent/skills/product-design-review/SKILL.md) skill.

### Add a skill

Create `agents/CodeAgent/skills/review-api/SKILL.md`, for example:

```markdown
---
name: review-api
description: Review a proposed API change for compatibility with existing clients.
---
Compare the old and new request and response formats. Show one example of each breaking change.
```

Run `./install.sh codex claude` again. It links each immediate subdirectory of
`skills/` containing `SKILL.md`, including its scripts and references. Restart
the client if the skill doesn't appear. Editing a linked skill needs no reinstall.
Only commit skills you can publish; this repository is public.

For another role, add `agents/<Name>/` with `AGENTS.md`, `CLAUDE.md` and
`skills/`. Use `ln -s AGENTS.md CLAUDE.md` inside that folder to share instructions.
Pass the folder name to `--profile`.

Each client has one global instructions file. To replace it, preview with
`./install.sh --dry-run --backup --profile ProductDesignAgent claude`, then
remove `--dry-run` if the plan is right. Previously installed skills remain
available. Use separate homes or VMs if roles need isolated skill sets.

## Local settings and updates

- **Zsh:** native Git, duration and ZMX prompt. Set `UFO_ICON=🪁` in `~/.zshrc.local` to replace 🛸. For an existing idle ZMX shell, check `jobs` first, then run `exec /bin/zsh -l` if no jobs are running or stopped. Reattaching alone doesn't reload Zsh.
- **Git:** the XDG config includes shared defaults. Keep identity and credentials in `~/.gitconfig`. If you already have `~/.config/git/config`, merge [git/include](git/include) into it instead of replacing it.
- **Vim:** put machine-specific settings in `~/.vimrc.local`.
- **Zed:** `./install.sh zed` copies only missing settings and keybindings. Zed can save private SSH hosts and paths, so these files aren't linked back into Git.

For a Git checkout, review changes and run `git pull --ff-only`. Linked files
update immediately; rerun the relevant install command to pick up new links.
Run `sh tests/smoke.sh` to check the bootstrap, profiles and available tools in disposable homes.
