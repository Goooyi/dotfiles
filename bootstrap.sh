#!/bin/sh
# Fetch once, then let the offline installer handle all configuration.
set -eu
url=https://github.com/Goooyi/dotfiles
ref=${DOTFILES_REF:-main}

fail() { echo "dotfiles: $*" >&2; exit 1; }

can_clone() {
  command -v git >/dev/null || return 1
  # On a fresh Mac /usr/bin/git may just launch the developer tools installer.
  if [ "$(command -v git)" = /usr/bin/git ] && command -v xcode-select >/dev/null; then
    xcode-select -p >/dev/null 2>&1
  fi
}

has_installer() {
  [ -f "$1/bootstrap.sh" ] && [ -f "$1/install.sh" ] && [ ! -L "$1/install.sh" ]
}

same_source() {
  [ ! -L "$dest" ] && has_installer "$dest" || return 1
  if [ -d "$dest/.git" ]; then
    [ "$ref" = main ] && [ "$(git -C "$dest" config --local --get remote.origin.url)" = "$url.git" ]
  else
    [ -f "$dest/.dotfiles-source" ] && grep -Fqx "$url@$ref" "$dest/.dotfiles-source"
  fi
}

bootstrap() {
  case ${HOME-} in /*) dest=$HOME/dotfiles ;; *) fail 'Set HOME to an absolute path' ;; esac
  case $ref in
    main) ;;
    *[!0-9a-f]*) fail 'DOTFILES_REF must be main or a full commit SHA' ;;
    *) [ "${#ref}" -eq 40 ] || fail 'Expected a 40-character commit SHA' ;;
  esac

  if [ -e "$dest" ] || [ -L "$dest" ]; then
    same_source || fail "Refusing to replace or run a different checkout at $dest"
    echo "Using existing $dest (not updating)" >&2
    exec sh "$dest/install.sh" "$@"
  fi

  tmp=$(mktemp -d "$HOME/.dotfiles.XXXXXXXX")
  trap 'rm -rf "$tmp"' EXIT
  trap 'exit 1' HUP INT TERM
  tree=$tmp/dotfiles
  if [ "$ref" = main ] && can_clone; then
    GIT_TERMINAL_PROMPT=0 git clone -q --depth 1 --branch main "$url.git" "$tree" </dev/null
  else
    # Finish the download before extracting, even on shells without pipefail.
    curl -qfsSL --proto '=https' "$url/archive/$ref.tar.gz" > "$tmp/source.tar.gz"
    mkdir "$tree"
    tar -xzf "$tmp/source.tar.gz" -C "$tree" --strip-components=1
    printf '%s\n' "$url@$ref" > "$tree/.dotfiles-source"
  fi
  has_installer "$tree" || fail 'Missing installer'
  for arg do
    case $arg in --dry-run|-h|--help) sh "$tree/install.sh" "$@"; return ;; esac
  done
  # Move before linking: no symlink should ever point into the staging directory.
  mv "$tree" "$HOME/"
  sh "$dest/install.sh" "$@"
}

# Keep the entry point last so a partial download cannot run the function body.
bootstrap "$@"
