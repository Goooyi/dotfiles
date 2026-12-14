# Native Zsh prompt. Set UFO_ICON=🪁 for the kite instead of the saucer.
[[ -o interactive || -n ${UFO_TEST-} ]] || return 0
autoload -Uz add-zsh-hook
zmodload zsh/datetime || return 1
setopt prompt_percent
typeset -gF _ufo_started=0

_ufo_begin() { _ufo_started=$EPOCHREALTIME }

# Set dir, branch and flags in _ufo_draw. Follow symlinks just as Git does.
_ufo_git() {
  [[ -n $commands[git] ]] || return 0
  local here=${PWD:P} data tracked line
  local root=$here
  local -A seen
  while [[ $root != / && ! -e $root/.git ]]; do root=${root:h}; done
  [[ -e $root/.git || -n ${GIT_DIR-} ]] || return 0
  data=$(command git --no-optional-locks status --porcelain=v2 --branch \
    --show-stash --no-ahead-behind 2>/dev/null) || return 0
  [[ $root != / ]] && dir="…/${root:t}${here#"$root"}"
  # Drop the untracked list as a block. XY below means index / working tree.
  tracked=${data%%$'\n? '*}
  for line in ${(f)tracked}; do
    case $line in
      '# branch.head '*) branch=${line#\# branch.head } ;;
      '# stash '*) seen[stash]=1 ;;
      'u '*) seen[conflict]=1 ;;
      [12]' '*) seen[i$line[3]]=1; seen[w$line[4]]=1 ;;
    esac
  done
  [[ $branch == '(detached)' ]] && branch=HEAD
  [[ $seen[conflict] ]] && flags+='='
  [[ $seen[stash] ]] && flags+='$'
  [[ $seen[iD] || $seen[wD] ]] && flags+='✘'
  [[ $seen[iR] || $seen[wR] ]] && flags+='»'
  [[ $seen[wM] || $seen[wT] || $seen[wA] ]] && flags+='!'
  [[ $seen[iA] || $seen[iM] || $seen[iT] || $seen[iC] ]] && flags+='+'
  (( ${#tracked} < ${#data} )) && flags+='?'
  return 0
}

_ufo_draw() {
  local rc=$? now=$EPOCHREALTIME
  emulate -L zsh
  local dir=$PWD branch='' flags='' session=${ZMX_SESSION-}
  local header='%11v' duration='' tail='' arrow=''
  local -i seconds=0 keep=0
  (( _ufo_started > 0 )) && seconds=$(( now - _ufo_started ))
  _ufo_started=0
  [[ $PWD == "$HOME" || $PWD == "$HOME"/* ]] && dir="~${PWD#"$HOME"}"
  _ufo_git
  local -a parts=( "${(@s:/:)${dir#/}}" )
  (( $#parts > 3 )) && dir="…/${(j:/:)parts[-3,-1]}"
  dir=${dir//Documents/󰈙 }; dir=${dir//Downloads/ }
  dir=${dir//Music/ }; dir=${dir//Pictures/ }
  # Reserve psvar slots 11–14. %v inserts literal text even with PROMPT_SUBST.
  psvar[11,14]=("$dir" "$branch" "$flags" "$session")
  [[ $branch ]] && header+=' | %F{#d79921}%f %12v'
  [[ $flags ]] && header+=' %F{#d65d0e}%13v%f'
  header+=' | %T '
  [[ $session ]] && header+=' %14v '

  if (( seconds >= 2 )); then
    (( seconds >= 86400 )) && duration+="$((seconds/86400))d"
    (( seconds >= 3600 )) && duration+="$((seconds/3600%24))h"
    (( seconds >= 60 )) && duration+="$((seconds/60%60))m"
    duration+="$((seconds%60))s"
    tail="took %B%F{yellow}${duration}%f%b "
    keep=$(( 6 + ${#duration} ))  # 'took ' plus the trailing space
  fi
  (( rc )) && arrow='%B%F{red}%f%b'

  # Zsh 5.9 can spin expanding a negative-width truncation before the PTY reports its size.
  (( COLUMNS > 0 )) || COLUMNS=80
  # Negative widths reserve cells at the right margin on every Zsh redraw.
  # macOS Zsh escapes some emoji in %v. Only interpolate known two-cell literals.
  local icon=🛸
  [[ ${UFO_ICON-} == 🪁 ]] && icon=🪁
  PROMPT=$'\n'"╭%{${icon}%2G%} %-$((keep+1))<…<${header}"
  PROMPT+="%-${keep}>>${(l:512::─:)}%-0<…<${tail}%<<"$'\n'"╰─${arrow} "
}

add-zsh-hook preexec _ufo_begin
add-zsh-hook precmd _ufo_draw
