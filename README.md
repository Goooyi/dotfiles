# dotfiles

[![macOS and Linux tests](https://github.com/Goooyi/dotfiles/actions/workflows/check.yml/badge.svg?branch=main)](https://github.com/Goooyi/dotfiles/actions/workflows/check.yml)

Modular configuration for Zsh, Git, Vim, Zed, Codex and Claude Code on macOS and Linux.
Use the full shell setup on a workstation or install just the agent profiles in a container or VM.
The installer runs as your user and doesn't install packages or change your login shell.

## Quick start

Install the default components (`zsh`, `git`, `vim`):

```sh
curl -fsSL https://raw.githubusercontent.com/Goooyi/dotfiles/main/bootstrap.sh | sh
```

To review the files and preview changes first:

```sh
git clone https://github.com/Goooyi/dotfiles.git ~/dotfiles
cd ~/dotfiles
./install.sh --dry-run
```

The [bootstrap script](bootstrap.sh) uses Git when available and falls back to a tarball
with `curl` and `tar`. It reuses an existing checkout without updating it. Keep `~/dotfiles`
in place because most installed files are symlinks.

## Components

```text
./install.sh [--dry-run] [--backup] [--profile NAME] [component ...]
```

The [installer](install.sh) works offline from the checkout. `./install.sh git vim` installs
only Git and Vim settings. `./install.sh core zed` adds Zed to the default set.

| Component | What it configures |
| --- | --- |
| `core` | Shorthand for `zsh git vim`. The default when no components are specified. |
| [`zsh`](zsh/) | Shell history, completion and a native prompt with Git status and command duration. |
| [`git`](git/) | Shared Git defaults via an include, plus an initial global ignore file. Leaves `~/.gitconfig` intact. |
| [`vim`](vim/.vimrc) | Editing, navigation, file browsing and terminal clipboard integration. |
| [`zed`](zed/) | Copies missing settings and keybindings so editor-written changes stay outside the checkout. |
| [`codex` and `claude`](#agent-profiles-and-skills) | Global instructions and individual skill directories for the selected clients. |

### Existing configurations

By default, a conflicting path stops installation before any files are changed.
Use `./install.sh --dry-run --backup git vim` to preview replacements, then omit
`--dry-run` to apply them. Backups are saved alongside the originals as
`*.pre-dotfiles-<timestamp>-<pid>`. The installer never moves real directories.

If you already have `~/.config/git/config`, you can merge [the include](git/include)
into it instead of replacing it. Zsh and Vim load optional overrides from
`~/.zshrc.local` and `~/.vimrc.local`.

## Agent profiles and skills

A **profile** supplies instructions and skills. A **client** determines where they are linked.
Choose one or both clients without installing any shell or editor configuration.

| Client | Global instructions | Personal skills |
| --- | --- | --- |
| [`codex`](https://developers.openai.com/codex/skills/) | `~/.codex/AGENTS.md` | `~/.agents/skills/<name>/` |
| [`claude`](https://code.claude.com/docs/en/skills) | `~/.claude/CLAUDE.md` | `~/.claude/skills/<name>/` |

`CODEX_HOME` overrides the Codex instructions directory, but not its skills path.
`CLAUDE_CONFIG_DIR` overrides both Claude Code paths.

[CodeAgent](agents/CodeAgent/) is the default profile and currently contains instructions only.
Install it for both clients on a fresh machine:

```sh
curl -fsSL https://raw.githubusercontent.com/Goooyi/dotfiles/main/bootstrap.sh | sh -s -- codex claude
```

[ProductDesignAgent](agents/ProductDesignAgent/) includes the
[product-design-review](agents/ProductDesignAgent/skills/product-design-review/SKILL.md) skill.
Install it for Claude Code only from the checkout:

```sh
./install.sh --profile ProductDesignAgent claude
```

For remote installs, pass the same options after `sh -s --`. Each client has one global
instructions file. When switching profiles, use `--dry-run --backup` to review the replacement.
Switching does **not** remove previously installed skills.

### Add a skill or profile

Create `agents/<Profile>/skills/<name>/SKILL.md`. For example, save the following as
`agents/CodeAgent/skills/review-api/SKILL.md`:

```markdown
---
name: review-api
description: Check an API change for compatibility with existing clients.
---
Compare the old and new request and response formats. Give a concrete example of each breaking change.
```

Run `./install.sh codex claude` to link the new CodeAgent skill. The installer links the
whole skill directory, including scripts and references. Edits to linked files need no
reinstall. Restart the client if it hasn't picked up a new skill.

To create a profile, add `agents/<Profile>/` with `AGENTS.md`, `CLAUDE.md` and `skills/`.
The two instruction files can share content via a symlink. Pass the directory name to `--profile`.

## Updating and testing

For a Git checkout, run `git pull --ff-only` to update linked files. Rerun the install
command for your components to create any new links. Copied files are not synchronized.

Run `sh tests/smoke.sh` to test installation, conflict handling, agent profiles and the
available tools in temporary home directories.
