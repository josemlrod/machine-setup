# Helpers shared by install.sh, the OS files and the steps. Sourced, not run.

if [[ -t 1 ]]; then
  c_dim=$'\e[2m' c_green=$'\e[32m' c_yellow=$'\e[33m' c_red=$'\e[31m' c_bold=$'\e[1m' c_off=$'\e[0m'
else
  c_dim='' c_green='' c_yellow='' c_red='' c_bold='' c_off=''
fi

heading() { printf '\n%s== %s%s\n' "$c_bold" "$*" "$c_off"; }
ok()      { printf '  %sok%s        %s\n' "$c_green" "$c_off" "$*"; }
skip()    { printf '  %sskip%s      %s\n' "$c_dim" "$c_off" "$*"; }
info()    { printf '  %s\n' "$*"; }
warn()    { printf '  %swarn%s      %s\n' "$c_yellow" "$c_off" "$*" >&2; }
fail()    { printf '  %sfail%s      %s\n' "$c_red" "$c_off" "$*" >&2; return 1; }

have() { command -v "$1" >/dev/null 2>&1; }

# Check that commands an earlier step installs are there. A step starts with
#   needs python3 git || return "$NEEDS_RC"
# so a dry run (where nothing was installed) skips the step, and a real run fails it.
needs() {
  local cmd
  for cmd in "$@"; do
    have "$cmd" && continue
    if [[ $DRY_RUN == 1 ]]; then
      skip "needs $cmd, which an earlier step installs"
    else
      printf '  %sfail%s      needs %s, which is not installed\n' "$c_red" "$c_off" "$cmd" >&2
    fi
    return 1
  done
}

# Print a command the way `run` does.
show_cmd() { printf '  %s+ %s%s\n' "$c_dim" "$*" "$c_off"; }

# Run a command, or only print it with --dry-run.
run() {
  show_cmd "$@"
  [[ $DRY_RUN == 1 ]] && return 0
  "$@"
}

# Shell files the repo links. Third-party installers like to append PATH lines
# to them, which would edit the repo, so run_installer puts them back afterward.
SHELL_FILES=("$HOME/.zshrc" "$HOME/.zshenv")

# Download an install script and run it with `shell`, passing any extra args.
#   run_installer NAME URL SHELL [ARGS...]
run_installer() {
  local name=$1 url=$2 shell=$3
  shift 3
  info "installing $name from $url"
  if [[ $DRY_RUN == 1 ]]; then
    show_cmd "$shell <(curl -fsSL $url) $*"
    return 0
  fi

  # Remember each shell file that links into the repo: its link target and content.
  local snap rc=0 f base target
  snap=$(mktemp -d)
  for f in "${SHELL_FILES[@]}"; do
    target=$(readlink "$f" 2>/dev/null) || continue
    [[ $target == "$REPO"/* ]] || continue
    base=$(basename "$f")
    printf '%s' "$target" > "$snap/$base.target"
    cp "$target" "$snap/$base"
  done

  local script
  script=$(mktemp)
  if ! curl -fsSL "$url" -o "$script"; then
    rm -rf "$snap" "$script"
    fail "could not download $url"
    return 1
  fi
  "$shell" "$script" "$@" || rc=$?
  rm -f "$script"

  for f in "${SHELL_FILES[@]}"; do
    base=$(basename "$f")
    [[ -f $snap/$base.target ]] || continue
    target=$(cat "$snap/$base.target")
    if [[ $(readlink "$f" 2>/dev/null) != "$target" ]]; then
      # The installer replaced the link with a file (sed -i does that).
      warn "$name replaced $f; kept its version as $f.$name-edit and relinked the repo file"
      mv "$f" "$f.$name-edit"
      ln -s "$target" "$f"
    fi
    if ! cmp -s "$snap/$base" "$target"; then
      warn "$name edited $f (the repo file); undid it. What it added:"
      diff "$snap/$base" "$target" | sed 's/^/      /' >&2 || true
      cp "$snap/$base" "$target"
    fi
  done
  rm -rf "$snap"
  return "$rc"
}

# Print the user's login shell.
login_shell() {
  local user
  user=$(id -un)
  if [[ $OS == macos ]]; then
    dscl . -read "/Users/$user" UserShell | awk '{print $2}'
  else
    getent passwd "$user" | cut -d: -f7
  fi
}

# Read a list file: drop comments and blank lines.
read_list() {
  sed -e 's/#.*//' -e '/^[[:space:]]*$/d' "$1"
}
