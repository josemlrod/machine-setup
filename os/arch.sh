# Arch Linux, including Omarchy. Sourced by install.sh.
#
# Each OS file defines the same functions:
#   os_packages       install the OS's own package lists
#   os_packages_status
#   os_remote         turn on what phones and other machines connect through
#   os_remote_status
export BREW_PREFIX=/home/linuxbrew/.linuxbrew

missing_pacman() {
  local p
  for p in $(read_list "$1"); do
    pacman -Q "$p" >/dev/null 2>&1 || printf '%s\n' "$p"
  done
}

os_packages() {
  local missing
  missing=$(missing_pacman "$REPO/packages/arch.txt" | xargs)
  if [[ -n $missing ]]; then
    # -Syu: Arch doesn't support installing from a stale package list, so this
    # also upgrades the system, like `omarchy-update` does.
    # shellcheck disable=SC2086
    run sudo pacman -Syu --needed --noconfirm $missing
  else
    ok "pacman packages"
  fi

  missing=$(missing_pacman "$REPO/packages/aur.txt" | xargs)
  if [[ -z $missing ]]; then
    ok "AUR packages"
    return 0
  fi
  have yay || install_yay
  # shellcheck disable=SC2086
  run yay -S --needed --noconfirm $missing
}

# Omarchy ships yay. Plain Arch doesn't, so build it from the AUR.
install_yay() {
  local dir
  dir=$(mktemp -d)
  run git clone https://aur.archlinux.org/yay-bin.git "$dir/yay-bin"
  if [[ $DRY_RUN == 1 ]]; then
    show_cmd "(cd $dir/yay-bin && makepkg -si --noconfirm)"
  else
    (cd "$dir/yay-bin" && makepkg -si --noconfirm)
  fi
  rm -rf "$dir"
}

os_packages_status() {
  local p
  for p in $(read_list "$REPO/packages/arch.txt") $(read_list "$REPO/packages/aur.txt"); do
    if pacman -Q "$p" >/dev/null 2>&1; then ok "$p"; else warn "$p missing"; fi
  done
}

os_remote() {
  local svc
  for svc in sshd tailscaled; do
    if systemctl is-enabled --quiet "$svc" 2>/dev/null && systemctl is-active --quiet "$svc"; then
      ok "$svc is enabled and running"
    else
      run sudo systemctl enable --now "$svc"
    fi
  done
}

os_remote_status() {
  local svc
  for svc in sshd tailscaled; do
    if systemctl is-active --quiet "$svc" 2>/dev/null; then ok "$svc running"; else warn "$svc not running"; fi
  done
  if tailscale status >/dev/null 2>&1; then ok "tailscale signed in"; else warn "tailscale not signed in"; fi
}
