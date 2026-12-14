#!/bin/sh
# Local, offline installation. The checkout must stay in place after linking.
set -eu
: "${HOME:?Set HOME to a writable directory}"
repo=$(CDPATH='' cd -P "$(dirname "$0")" && pwd)
config=${XDG_CONFIG_HOME:-$HOME/.config}
profile=''
dry=0 backup='' conflicts=0

usage() {
  echo 'Usage: ./install.sh [--dry-run] [--backup] [--profile NAME] [component ...]'
  echo 'Components: core (default: zsh git vim), zsh, git, vim, zed, codex, claude'
  echo 'Profile: folder under agents/ for codex or claude (default: CodeAgent)'
}
while [ "$#" -gt 0 ]; do
  case $1 in
    --dry-run) dry=1 ;;
    --backup) backup=.pre-dotfiles-$(date -u +%Y%m%dT%H%M%SZ)-$$ ;;
    --profile)
      case ${2-} in ''|*[!A-Za-z0-9_-]*) echo 'Invalid profile name' >&2; exit 2 ;; esac
      profile=$2
      shift ;;
    -h|--help) usage; exit 0 ;;
    *) break ;;
  esac
  shift
done
agent=$repo/agents/${profile:-CodeAgent}
if [ -n "$profile" ]; then
  if [ ! -d "$agent" ] || [ -L "$agent" ]; then echo "Unknown profile: $profile" >&2; exit 2; fi
  case " $* " in
    *' codex '*|*' claude '*) ;;
    *) echo 'Choose codex, claude or both with --profile' >&2; exit 2 ;;
  esac
fi
[ "$#" -gt 0 ] || set -- core

deploy() {
  src=$1 dst=$2 mode=${3:-link}
  case $dst in /*) ;; *) echo "Expected absolute path: $dst" >&2; exit 1 ;; esac
  [ -e "$src" ] || { echo "Missing source: $src" >&2; exit 1; }
  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then return 0; fi
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    # Keep app-written files local. Only Git needs a specific include to be active.
    if [ "$mode" = seed ] && [ -f "$dst" ]; then
      if [ "$src" != "$repo/git/include" ] || grep -Eq '^[[:space:]]*path[[:space:]]*=[[:space:]]*\./dotfiles$' "$dst"; then
        return 0
      fi
    fi
    if [ -z "$backup" ] || { [ ! -f "$dst" ] && [ ! -L "$dst" ]; } ||
       [ -e "$dst$backup" ] || [ -L "$dst$backup" ]; then
      echo "Conflict: $dst" >&2
      conflicts=1
      return 0
    fi
    if [ "$phase" = plan ]; then
      printf 'backup %s -> %s\n' "$dst" "$dst$backup"
    else
      mv "$dst" "$dst$backup"
    fi
  fi
  if [ "$phase" = plan ]; then
    printf '%s %s <- %s\n' "$mode" "$dst" "${src#"$repo"/}"
    return 0
  fi
  mkdir -p "${dst%/*}"
  if [ "$mode" = seed ]; then cp "$src" "$dst"; else ln -s "$src" "$dst"; fi
}

skills() {
  for skill in "$agent"/skills/*; do
    [ -f "$skill/SKILL.md" ] || continue
    deploy "$skill" "$1/${skill##*/}"
  done
}

files() {
  for group do
    case $group in
      core) files zsh git vim ;;
      zsh)
        [ "${DOTFILES_SKIP_ZSH:-0}" != 1 ] || continue
        deploy "$repo/zsh/prompt.zsh" "$config/zsh/prompt.zsh"
        deploy "$repo/zsh/.zshrc" "${ZDOTDIR:-$HOME}/.zshrc" ;;
      git)
        deploy "$repo/git/config" "$config/git/dotfiles"
        deploy "$repo/git/include" "$config/git/config" seed
        deploy "$repo/git/ignore" "$config/git/ignore" seed ;;
      vim) deploy "$repo/vim/.vimrc" "$HOME/.vimrc" ;;
      zed)
        # Zed stores SSH hosts and local paths in these files. Never link them into Git.
        deploy "$repo/zed/settings.json" "$config/zed/settings.json" seed
        deploy "$repo/zed/keymap.json" "$config/zed/keymap.json" seed ;;
      codex)
        deploy "$agent/AGENTS.md" "${CODEX_HOME:-$HOME/.codex}/AGENTS.md"
        skills "$HOME/.agents/skills" ;;
      claude)
        deploy "$agent/CLAUDE.md" "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/CLAUDE.md"
        skills "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills" ;;
      *) echo "Unknown component: $group" >&2; usage >&2; exit 2 ;;
    esac
  done
}

# Check the entire selection before touching a user's existing files.
phase=plan
files "$@"
if [ "$conflicts" -ne 0 ]; then
  echo 'No changes. Move conflicts aside or use --backup for files and symlinks.' >&2
  exit 1
fi
[ "$dry" -eq 0 ] || exit 0
phase=apply
files "$@"
