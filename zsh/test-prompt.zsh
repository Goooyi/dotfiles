#!/bin/zsh -f
# Run from the checkout: zsh -f zsh/test-prompt.zsh
emulate -R zsh
setopt err_exit extendedglob
export UFO_TEST=1 GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null
unset GIT_DIR GIT_COMMON_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_CONFIG_COUNT GIT_CONFIG_PARAMETERS ZMX_SESSION UFO_ICON
export GIT_AUTHOR_NAME=Test GIT_AUTHOR_EMAIL=test@example.invalid
export GIT_COMMITTER_NAME=Test GIT_COMMITTER_EMAIL=test@example.invalid
source ${0:A:h}/prompt.zsh
source ${0:A:h}/prompt.zsh
work=$(mktemp -d) || exit 1
trap 'rm -rf -- "$work"' EXIT
cd "$work"
COLUMNS=80
fail() { print -ru2 -- "FAIL: $1: ${(%%)PROMPT}"; exit 1 }
check() {
  _ufo_draw
  local text=${(%%)PROMPT}
  text=${text//$'\e'\[[0-9\;]#m/}
  [[ $text == *"$1"* ]] || fail "$1"
}
# Re-expand the SAME prompt, as Zsh does on resize. Don't run precmd or Git.
check_widths() {
  local row cells width icon=${2:-🛸}
  for width in 80 44 104 28 85; do
    COLUMNS=$width
    row=${(%%)PROMPT}
    row=${${(f)row}[1]}
    row=${row//$'\e'\[[0-9\;]#m/}
    cells=${row/$icon/XX}
    (( ${(m)#cells} == width )) || fail "width $width: $row"
    [[ $row == "╭$icon "*'─'*"${1-}" ]] || fail "layout $width: $row"
  done
  COLUMNS=80
}
psvar[1]='unrelated'
[[ ${(M)#precmd_functions:#_ufo_draw} == 1 ]] || fail 'duplicate precmd'
[[ ${(M)#preexec_functions:#_ufo_begin} == 1 ]] || fail 'duplicate preexec'
COLUMNS=0
_ufo_draw
(( COLUMNS > 0 )) || { print -u2 'FAIL: zero-width prompt'; exit 1; }
check '╰─ '
check_widths
UFO_ICON=🪁
check '╭🪁 '
check_widths '' 🪁
unset UFO_ICON
false || _ufo_draw
[[ $PROMPT == *'%F{red}'* ]] || fail 'exit status'
_ufo_started=$((EPOCHREALTIME-60.1)); check '1m0s'
check_widths 'took 1m0s '
check '╰─ '
[[ $PROMPT != *'took '* ]] || fail 'stale duration'
# A plugin can enable these after the prompt was already assembled.
UFO_ICON='$(touch INJECTED)'
ZMX_SESSION='dev%F{red}$(touch INJECTED)!'
_ufo_draw
setopt prompt_subst prompt_bang
[[ ${(%%)PROMPT} == *"$ZMX_SESSION"* ]] || fail 'session not literal'
print -rP -- "$PROMPT" >/dev/null
[[ ! -e INJECTED ]] || fail 'prompt injection'
unset ZMX_SESSION UFO_ICON
mkdir -p '100%/line'$'\n''break'; cd '100%/line'$'\n''break'
check '100%/line'
[[ ${(%%)PROMPT} != *$'line\nbreak'* ]] || fail 'raw control character'
cd "$work"
git init -q -b main demo
cd demo
check '…/demo |  main |'
print original > file; check 'main ? |'
git add -N file; check 'main ! |'
git add file; check 'main + |'
print edit > file; : > other; check 'main !+? |'
ZMX_SESSION=dev; _ufo_started=$((EPOCHREALTIME-3.1)); check ' dev '
check_widths 'took 3s '
unset ZMX_SESSION
git commit -qm initial
git stash push -qu; check 'main $ |'
git mv file renamed; check 'main $» |'
print changed > renamed; check 'main $»! |'
git restore renamed; git mv renamed file
git stash pop -q
rm file; check 'main ✘? |'
git switch -qc 'topic%F{red}$(true)'; check 'topic%F{red}$(true)'
git switch -q --detach; check ' HEAD '
mkdir -p x/y/z; cd x/y/z; check '…/x/y/z'
check_widths
COLUMNS=20
[[ ${(%%)PROMPT} == *'╭🛸 …'* ]] || fail 'narrow prompt'
COLUMNS=80
ln -s "$work/demo/x/y" "$work/alias"
cd "$work/alias"; check '…/demo/x/y |  HEAD'
git worktree add -q --detach "$work/linked"
cd "$work/linked"; check '…/linked |  HEAD'
cd "$work"
HOME=$work
mkdir -p Documents/project; cd Documents/project
check '~/󰈙 /project'
[[ ${(%%)PROMPT} != *''* ]] || fail 'stale worktree'
[[ $psvar[1] == unrelated ]] || fail 'clobbered other psvar slots'
print 'Prompt checks passed.'
