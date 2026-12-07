# Homebrew. Login shells get this from the OS, but Ghostty on Linux starts
# non-login shells, so set it up here when brew isn't on PATH yet.
if ! command -v brew >/dev/null 2>&1; then
  for brew_bin in /opt/homebrew/bin/brew /home/linuxbrew/.linuxbrew/bin/brew; do
    [[ -x $brew_bin ]] && eval "$($brew_bin shellenv)" && break
  done
  unset brew_bin
fi

export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="robbyrussell"
zstyle ':omz:update' mode auto
plugins=(git)
source $ZSH/oh-my-zsh.sh

if [[ $OSTYPE == darwin* ]]; then
  export PNPM_HOME="$HOME/Library/pnpm"
else
  export PNPM_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/pnpm"
fi
# pnpm 10 and later put global commands in $PNPM_HOME/bin; older ones in $PNPM_HOME.
case ":$PATH:" in
  *":$PNPM_HOME:"*) ;;
  *) export PATH="$PNPM_HOME/bin:$PNPM_HOME:$PATH" ;;
esac

export PATH="$HOME/.local/bin:$HOME/.opencode/bin:$HOME/.bun/bin:$PATH"
export EDITOR="nvim"

if command -v wt >/dev/null 2>&1; then eval "$(command wt config shell init zsh)"; fi
if command -v zoxide >/dev/null 2>&1; then eval "$(zoxide init zsh)"; fi

bindkey -v

wt-clean() {
  emulate -L zsh
  setopt pipefail
  local candidates selected reply

  candidates=$(
    wt --config-set 'list.json-schema=2' list --format=json |
      jq -r '.items[] | select(.worktree and (.worktree.main | not) and (.worktree.current | not)) | (.branch // .worktree.path)'
  ) || return 1

  if [[ -z "$candidates" ]]; then
    print -r -- 'No removable worktrees.'
    return 0
  fi

  selected=$(
    print -r -- "$candidates" |
      fzf --multi --bind 'ctrl-a:select-all,ctrl-d:deselect-all' \
          --header 'Tab: toggle | Ctrl-A: all | Ctrl-D: clear | Enter: select | Esc: cancel'
  ) || return 0
  [[ -n "$selected" ]] || return 0

  print -r -- "$selected"
  read -r "reply?Delete these worktrees and their branches? [y/N] "
  [[ "$reply" == [yY] ]] || return 0
  wt remove --force --force-delete "${(@f)selected}"
}

# Inspect local servers and stop a listener by port, with confirmation.
ports() {
  emulate -L zsh
  local owner="$(id -u)" matches port reply pid result
  local -aU pids

  case "${1:-list}" in
    list)
      if (( $# > 1 )); then
        print -u2 -- 'Usage: ports | ports node | ports stop PORT'
        return 1
      fi
      command lsof -nP -a -u "$owner" -iTCP -sTCP:LISTEN
      result=$?
      if (( result == 1 )); then
        print -r -- 'No listening TCP ports found for your user.'
        return 0
      fi
      return "$result"
      ;;
    node)
      if (( $# != 1 )); then
        print -u2 -- 'Usage: ports node'
        return 1
      fi
      matches=$(command pgrep -u "$owner" -x node)
      result=$?
      (( result > 1 )) && return "$result"
      if [[ -z "$matches" ]]; then
        print -r -- 'Node processes: 0'
        return 0
      fi
      pids=("${(@f)matches}")
      print -r -- "Node processes: ${#pids}"
      command ps -ww -p "${(j:,:)pids}" -o pid,ppid,args
      ;;
    stop)
      port="$2"
      if (( $# != 2 )) || [[ "$port" != <-> || ${#port} -gt 5 ]]; then
        print -u2 -- 'Usage: ports stop PORT, where PORT is 1-65535'
        return 1
      fi
      port=$(( 10#$port ))
      if (( port < 1 || port > 65535 )); then
        print -u2 -- 'Port must be between 1 and 65535.'
        return 1
      fi
      matches=$(command lsof -nP -t -a -u "$owner" -iTCP:"$port" -sTCP:LISTEN)
      result=$?
      (( result > 1 )) && return "$result"
      if [[ -z "$matches" ]]; then
        print -r -- "No TCP listeners found for your user on port $port."
        return 0
      fi
      pids=("${(@f)matches}")
      command lsof -nP -a -u "$owner" -iTCP:"$port" -sTCP:LISTEN
      command ps -ww -p "${(j:,:)pids}" -o pid,ppid,args
      read -r "reply?Stop these processes? [y/N] " || return 1
      [[ "$reply" == [yY] ]] || return 0
      for pid in "${pids[@]}"; do
        # Skip processes that stopped listening while confirmation was pending.
        if command lsof -nP -t -a -p "$pid" -u "$owner" -iTCP:"$port" -sTCP:LISTEN >/dev/null 2>&1; then
          kill -TERM "$pid" || return 1
          print -r -- "Requested termination of PID $pid."
        else
          print -r -- "PID $pid is no longer listening on port $port; skipped."
        fi
      done
      ;;
    *)
      print -u2 -- 'Usage: ports | ports node | ports stop PORT'
      return 1
      ;;
  esac
}
