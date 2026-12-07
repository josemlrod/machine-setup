#!/usr/bin/env bash
# Set up this machine. Safe to run again: every step checks what's already there.
#
#   ./install.sh                 run every step
#   ./install.sh agents nvim     run only these steps
#   ./install.sh --dry-run       print what would change, change nothing
#   ./install.sh status          show what's installed and what's missing
#   ./install.sh capture         copy app settings changed on this machine back into the repo
set -uo pipefail

REPO=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
STEPS=(packages shell config languages nvim github agents t3 herdr remote)
DRY_RUN=0

# shellcheck source=lib/common.sh
source "$REPO/lib/common.sh"

case "$(uname -s)" in
  Darwin) OS=macos ;;
  Linux)
    if [[ -f /etc/arch-release ]]; then
      OS=arch
    else
      echo "This Linux distro has no os/<distro>.sh yet. Copy os/arch.sh and change it." >&2
      exit 1
    fi
    ;;
  *) echo "Unsupported OS: $(uname -s)" >&2; exit 1 ;;
esac
# shellcheck source=os/arch.sh
source "$REPO/os/$OS.sh"
export OS

for f in "$REPO"/steps/*.sh; do
  # shellcheck source=/dev/null
  source "$f"
done

# Tools installed earlier in this run must be found by later steps.
if [[ $OS == macos ]]; then
  export PNPM_HOME="$HOME/Library/pnpm"
else
  export PNPM_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/pnpm"
fi
export PATH="$HOME/.local/bin:$HOME/.opencode/bin:$HOME/.bun/bin:$HOME/.cargo/bin:$PNPM_HOME/bin:$PNPM_HOME:$BREW_PREFIX/bin:$BREW_PREFIX/sbin:$PATH"

usage() { sed -n '2,8s/^# \{0,1\}//p' "$0"; }

command=install
selected=()
for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1 ;;
    -h | --help) usage; exit 0 ;;
    status | capture) command=$arg ;;
    *)
      if declare -F "step_$arg" >/dev/null; then
        selected+=("$arg")
      else
        echo "Unknown step: $arg. Steps: ${STEPS[*]}" >&2
        exit 1
      fi
      ;;
  esac
done
((${#selected[@]})) || selected=("${STEPS[@]}")
export NEEDS_RC=$((1 - DRY_RUN))  # see needs() in lib/common.sh

if [[ $command == capture ]]; then
  python3 "$REPO/lib/config.py" capture
  exit $?
fi

if [[ $command == status ]]; then
  for s in "${selected[@]}"; do
    heading "$s"
    "status_$s" 2>&1  # warnings go to stderr; keep them under their heading
  done
  exit 0
fi

[[ $DRY_RUN == 1 ]] && printf '%sDry run: nothing will change.%s\n' "$c_bold" "$c_off"
failed=()
for s in "${selected[@]}"; do
  heading "$s"
  # Each step runs in a subshell that stops at its first error, and the next step
  # still runs. Don't write `( ... ) || ...` here: bash turns off set -e inside a
  # command that `||` or `if` tests, so the step would carry on past errors.
  (set -e; "step_$s")
  # shellcheck disable=SC2181
  [[ $? == 0 ]] || failed+=("$s")
done

heading "done"
if ((${#failed[@]})); then
  warn "these steps failed: ${failed[*]}. Fix the error above, then run ./install.sh ${failed[*]}"
fi

[[ $DRY_RUN == 1 ]] && exit 0
cat <<EOF

Left for you to do by hand:
EOF
gh auth status >/dev/null 2>&1 || info "- Sign in to GitHub: gh auth login, then ./install.sh github"
compgen -G "$HOME/.ssh/id_*.pub" >/dev/null || info "- Make an SSH key and add it to GitHub: ssh-keygen -t ed25519 && gh ssh-key add ~/.ssh/id_ed25519.pub"
info "- Sign in to each agent: claude, codex, opencode (then /connect), agy"
if [[ $OS != macos ]] && ! tailscale status >/dev/null 2>&1; then
  info "- Sign in to Tailscale with SSH on: sudo tailscale up --ssh"
fi
info "- Open Herdr, then add this machine in the Herdr phone app (over Tailscale)"
info "- Open T3 Code and sign in to your agents. For the T3 phone app, turn on T3 Connect in Settings > Sharing & access, then sign in to the same account on the phone"
[[ $(basename "$(login_shell)") == zsh ]] && [[ $(basename "${SHELL:-}") != zsh ]] && info "- Log out and back in to start using zsh"
((${#failed[@]} == 0))
