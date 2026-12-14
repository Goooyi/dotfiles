#!/bin/sh
# End-to-end checks in disposable homes. Also runs on a bare BusyBox guest.
set -eu
repo=$(CDPATH='' cd -P "$(dirname "$0")/.." && pwd)
sh "$repo/tests/bootstrap.sh"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
unset CDPATH ZDOTDIR DOTFILES_SKIP_ZSH CODEX_HOME CLAUDE_CONFIG_DIR GIT_CONFIG_GLOBAL GIT_DIR GIT_WORK_TREE VIMINIT
export HOME="$work/home with spaces" GIT_CONFIG_NOSYSTEM=1
export XDG_CONFIG_HOME="$HOME/config" XDG_CACHE_HOME="$HOME/cache" XDG_DATA_HOME="$HOME/data"
mkdir -p "$HOME"
cd "$HOME"

install_files() { sh "$repo/install.sh" "$@" > "$work/plan"; }
fail() { echo "FAIL: $*" >&2; exit 1; }
install_files --dry-run
[ ! -e "$XDG_CONFIG_HOME" ] || fail 'dry-run created config'
[ ! -e .zshrc ] || fail 'dry-run installed Zsh'
if install_files git unknown 2>/dev/null; then fail 'accepted unknown component'; fi
[ ! -e "$XDG_CONFIG_HOME" ] || fail 'partial install on bad component'

printf 'local vim\n' > .vimrc
ln -s not-here .zshrc
if install_files 2>/dev/null; then fail 'overwrote conflicts'; fi
[ ! -e "$XDG_CONFIG_HOME" ] || fail 'partial install on conflict'
[ "$(readlink .zshrc)" = not-here ] || fail 'overwrote old symlink'
install_files --backup
[ "$(readlink .zshrc.pre-dotfiles-*)" = not-here ] || fail 'lost old symlink'
grep -qx 'local vim' .vimrc.pre-dotfiles-* || fail 'lost vimrc'
install_files
[ ! -s "$work/plan" ] || fail 'second install was not a no-op'
for f in .zshrc .vimrc config/zsh/prompt.zsh config/git/dotfiles; do
  [ -L "$f" ] || fail "not linked: $f"
  [ -f "$f" ] || fail "dangling link: $f"
done
[ ! -e .codex ] || fail 'installed Codex by default'
[ ! -e .claude ] || fail 'installed Claude by default'
[ ! -e config/zed ] || fail 'installed Zed by default'
install_files zed
for file in settings.json keymap.json; do
  [ ! -L "config/zed/$file" ] || fail 'Zed could write private settings into Git'
  cmp "config/zed/$file" "$repo/zed/$file"
done
printf 'local changes\n' > config/zed/settings.json
install_files zed
grep -qx 'local changes' config/zed/settings.json || fail 'overwrote Zed settings'

if install_files --profile Missing codex 2>/dev/null; then fail 'unknown profile'; fi
if install_files --profile ../agents/CodeAgent codex 2>/dev/null; then fail 'profile traversal'; fi
if install_files --profile CodeAgent 2>/dev/null; then fail 'missing client'; fi
mkdir -p .claude/skills/mine
install_files codex claude
cmp .codex/AGENTS.md "$repo/agents/CodeAgent/AGENTS.md"
cmp .claude/CLAUDE.md "$repo/agents/CodeAgent/CLAUDE.md"
[ -d .claude/skills/mine ] || fail 'overwrote existing skills'
[ ! -e .agents/skills/product-design-review ] || fail 'mixed profiles'
if install_files --profile ProductDesignAgent claude 2>/dev/null; then fail 'replaced active instructions'; fi
[ ! -e .claude/skills/product-design-review ] || fail 'partially changed profile'

# Test a new skill without touching the checkout or a real agent directory.
fixture=$work/fixture
mkdir -p "$fixture/agents/CodeAgent/skills/sample"
cp "$repo/install.sh" "$fixture/"
cp "$repo/agents/CodeAgent/AGENTS.md" "$repo/agents/CodeAgent/CLAUDE.md" "$fixture/agents/CodeAgent/"
printf 'sample\n' > "$fixture/agents/CodeAgent/skills/sample/SKILL.md"
CODEX_HOME=$HOME/custom CLAUDE_CONFIG_DIR=$HOME/other sh "$fixture/install.sh" codex claude > "$work/plan"
[ -f custom/AGENTS.md ] || fail 'ignored CODEX_HOME'
[ -f other/CLAUDE.md ] || fail 'ignored CLAUDE_CONFIG_DIR'
for skill in .agents/skills/sample other/skills/sample; do
  [ -L "$skill" ] || fail "skill not linked: $skill"
  grep -qx sample "$skill/SKILL.md" || fail 'incorrect skill contents'
done

if command -v git >/dev/null; then
  [ ! -L config/git/config ] || fail 'writable Git settings linked into checkout'
  git config --global user.name 'Local User'
  git init -q .
  [ "$(git config --get init.defaultBranch)" = main ] || fail 'Git defaults not included'
  git check-ignore -q .DS_Store || fail 'global ignore not loaded'
  install_files git
  [ "$(git config --get user.name)" = 'Local User' ] || fail 'lost Git identity'
  printf '[user]\n  name = Override\n' > .gitconfig
  install_files git
  [ "$(git config --get user.name)" = Override ] || fail 'changed ~/.gitconfig'
fi
if command -v zsh >/dev/null; then
  case $(uname -s) in Darwin) LC_ALL=en_US.UTF-8 ;; *) LC_ALL=C.UTF-8 ;; esac
  export LC_ALL
  # A still-installed Starship must not take over new shells.
  mkdir -p .local/bin
  printf '#!/bin/sh\ntouch starship-called\n' > .local/bin/starship
  chmod +x .local/bin/starship
  TERM=xterm-256color ZMX_SESSION=demo zsh -ic '
    (( $+functions[_ufo_draw] && ! $+functions[prompt_starship_precmd] )) || exit 1
    _ufo_draw
    (( COLUMNS > 0 )) || exit 1
    [[ ${(%%)PROMPT} == *" demo "* ]]' || fail 'native ZMX prompt not loaded'
  [ ! -e starship-called ] || fail 'started Starship'
  TERM=dumb zsh -ic '(( ! $+functions[_ufo_draw] ))' || fail 'rich prompt on dumb terminal'
  if command -v git >/dev/null; then zsh -f "$repo/zsh/test-prompt.zsh"; fi
fi
if command -v vim >/dev/null; then
  vim -Nu "$HOME/.vimrc" -n -i NONE -es -c 'if !&number || !&expandtab | cquit | endif' -c 'qa!'
fi
echo 'Dotfiles smoke checks passed.'
