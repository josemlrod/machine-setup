# Arch Linux, including Omarchy. Sourced by install.sh.
#
# Each OS file defines the same functions:
#   os_packages       install the OS's own package lists
#   os_packages_status
#   os_remote         turn on what the Herdr phone app and other machines connect through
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
    # Arch doesn't support installing from a stale package list, so upgrade the
    # system first. Omarchy blocks a direct `pacman -Syu` with a pre-transaction
    # hook, so there the upgrade goes through `omarchy update` and pacman only
    # installs.
    if have omarchy-update; then
      run omarchy-update -y
      # shellcheck disable=SC2086
      run sudo pacman -S --needed --noconfirm $missing
    else
      # shellcheck disable=SC2086
      run sudo pacman -Syu --needed --noconfirm $missing
    fi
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

# The Herdr phone app reaches this machine over SSH. SSH goes through Tailscale SSH,
# not sshd: sshd's defaults accept passwords on every network, and Tailscale SSH
# only answers on the tailnet and needs no keys. sshd stays off.
tailscale_ssh_on() {
  tailscale debug prefs 2>/dev/null | grep -q '"RunSSH": *true'
}

os_remote() {
  if systemctl is-enabled --quiet tailscaled 2>/dev/null && systemctl is-active --quiet tailscaled; then
    ok "tailscaled is enabled and running"
  else
    run sudo systemctl enable --now tailscaled
  fi
  if ! tailscale status >/dev/null 2>&1; then
    info "Tailscale isn't signed in yet. Run: sudo tailscale up --ssh"
    return 0
  fi
  if tailscale_ssh_on; then
    ok "Tailscale SSH is on"
  else
    run sudo tailscale set --ssh
  fi
}

os_remote_status() {
  if systemctl is-active --quiet tailscaled 2>/dev/null; then ok "tailscaled running"; else warn "tailscaled not running"; fi
  if tailscale status >/dev/null 2>&1; then ok "tailscale signed in"; else warn "tailscale not signed in"; fi
  if tailscale_ssh_on; then ok "Tailscale SSH on"; else warn "Tailscale SSH off"; fi
}
