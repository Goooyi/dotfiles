#!/bin/sh
# Exercise the piped entry point without a GitHub connection or real home.
set -eu
repo=$(CDPATH='' cd -P "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
unset CDPATH ZDOTDIR XDG_CONFIG_HOME CODEX_HOME CLAUDE_CONFIG_DIR DOTFILES_REF DOTFILES_SKIP_ZSH
unset GIT_DIR GIT_WORK_TREE GIT_CONFIG_GLOBAL GIT_CONFIG_COUNT GIT_CONFIG_PARAMETERS
export GIT_ALLOW_PROTOCOL=file GIT_CONFIG_NOSYSTEM=1
export HOME="$work/home with spaces"
mkdir -p "$HOME" "$work/src" "$work/bin"
cd "$work"
cp -R "$repo/bootstrap.sh" "$repo/install.sh" "$repo/agents" "$repo/vim" src/

run() { sh -s -- "$@" < "$repo/bootstrap.sh" > "$work/plan"; }
fail() { echo "FAIL: $*" >&2; exit 1; }

# Never execute an unrelated script or replace someone else's checkout.
mkdir dotfiles
printf 'touch "%s"\n' "$HOME/unexpected" > dotfiles/install.sh
ln -s "$work/dotfiles" "$HOME/dotfiles"
if run vim 2>/dev/null; then fail 'accepted an unrelated symlink'; fi
[ ! -e "$HOME/unexpected" ] || fail 'ran a foreign installer'
rm "$HOME/dotfiles"

# Real tar extraction; the only download available is a local fixture.
tar -czf "$work/source.tar.gz" src
for cmd in sh mktemp tar gzip mkdir rmdir mv rm dirname ln readlink grep cat cmp; do
  ln -s "$(command -v "$cmd")" "bin/$cmd"
done
cat > bin/curl <<'SH'
#!/bin/sh
for url do :; done
[ "${url##*/}" = "${DOTFILES_REF:-main}.tar.gz" ] || exit 2
cat "$ARCHIVE"
SH
chmod +x bin/curl
export ARCHIVE="$work/source.tar.gz"
original_path=$PATH
pin=0123456789abcdef0123456789abcdef01234567
(
  PATH=$work/bin
  if (ARCHIVE=/dev/null run vim) 2>/dev/null; then fail 'accepted a broken archive'; fi
  run --dry-run --profile ProductDesignAgent codex claude
  rmdir "$HOME" || fail 'failed download or preview left files behind'
  mkdir "$HOME"
  run --profile ProductDesignAgent codex claude
  for file in .codex/AGENTS.md .claude/CLAUDE.md; do
    cmp "$HOME/$file" src/agents/ProductDesignAgent/AGENTS.md || fail "wrong instructions: $file"
  done
  for client in .agents .claude; do
    [ -f "$HOME/$client/skills/product-design-review/SKILL.md" ] || fail "missing $client skill"
  done
  [ ! -e "$HOME/.vimrc" ] || fail 'ignored component selection'
  (ARCHIVE=/dev/null run vim)
  [ -f "$HOME/.vimrc" ] || fail 'could not reuse snapshot offline'
  if DOTFILES_REF=$pin run vim 2>/dev/null; then fail 'ignored revision mismatch'; fi
)

if command -v git >/dev/null; then
  export HOME="$work/clone"
  mkdir "$HOME"
  git init -q -b main src
  git -C src add -f .
  git -C src -c user.name=Test -c user.email=test@example.invalid commit -qm fixture
  git config --global "url.file://$work/src.insteadOf" https://github.com/Goooyi/dotfiles.git
  run vim
  [ -d "$HOME/dotfiles/.git" ] || fail 'did not clone with Git'
  [ -f "$HOME/.vimrc" ] || fail 'clone links did not survive staging'
  printf 'local\n' > "$HOME/.vimrc"
  run vim
  grep -qx local "$HOME/.vimrc" || fail 'overwrote local edits'
  export HOME="$work/pinned"
  mkdir "$HOME"
  (PATH=$work/bin:$original_path DOTFILES_REF=$pin run vim)
  [ ! -e "$HOME/dotfiles/.git" ] || fail 'cloned moving main for a pinned request'
  [ -f "$HOME/.vimrc" ] || fail 'pin did not install'
fi
echo 'Bootstrap checks passed.'
