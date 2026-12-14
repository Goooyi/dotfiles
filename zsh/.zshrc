# Interactive Zsh only. No downloads, plugin manager or login-shell changes.
typeset -U path
if [[ $OSTYPE == darwin* && -d /opt/homebrew/bin ]]; then
  path=(/opt/homebrew/bin /opt/homebrew/sbin $path)
fi
path=("$HOME/.local/bin" $path)
export EDITOR=${EDITOR:-vim}
export VISUAL=${VISUAL:-$EDITOR}
export LESS=${LESS:--FRX}

HISTFILE=$HOME/.zsh_history
HISTSIZE=100000
SAVEHIST=100000
setopt extended_history inc_append_history hist_find_no_dups hist_ignore_all_dups
setopt hist_ignore_space auto_cd interactive_comments

alias ll='ls -lah' la='ls -A' l='ls -CF'
alias gs='git status -sb' ga='git add' gc='git commit' gp='git push'
alias gl='git log --oneline --decorate --graph -20'
alias v='vim'

gacp() {
  (( $# )) || { print -u2 'usage: gacp <commit message>'; return 1; }
  git add -A && git commit -m "$*" && git push origin HEAD
}

if [[ $TERM != dumb ]]; then
  zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'
  autoload -Uz compinit && compinit -i
  bindkey -e
  bindkey '^[[A' history-beginning-search-backward
  bindkey '^[[B' history-beginning-search-forward
  if (( $+commands[mise] )); then eval "$(mise activate zsh)"; fi
  if (( $+commands[starship] )); then
    eval "$(starship init zsh)"
  # Minimal guests often start in the C locale, where each UTF-8 byte is a character.
  elif [[ ${#:-🛸} == 1 && -r ${XDG_CONFIG_HOME:-$HOME/.config}/zsh/prompt.zsh ]]; then
    source "${XDG_CONFIG_HOME:-$HOME/.config}/zsh/prompt.zsh"
  else
    PROMPT='%~ %# '
  fi
fi

if [[ -r $HOME/.zshrc.local ]]; then source "$HOME/.zshrc.local"; fi
