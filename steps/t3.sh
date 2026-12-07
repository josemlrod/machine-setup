# T3 Code: the `t3` CLI, then the desktop app.
#
# On Arch the app is the AppImage Omarchy installs (it updates itself), not the
# t3code-bin AUR package: Omarchy replaces that package with the AppImage. On
# Omarchy the installer also themes the app and adds its launcher entry. On
# macOS the app comes from a cask in os_packages.

T3_APPIMAGE="$HOME/.local/share/t3code/T3-Code.AppImage"

step_t3() {
  if have t3; then
    ok "t3"
  else
    run_installer "T3 Code CLI" https://t3.codes/install.sh sh
  fi

  [[ $OS == arch ]] || return 0
  if [[ -x $T3_APPIMAGE ]]; then
    ok "T3 Code app"
  elif have omarchy-install-ai-t3-code; then
    # Asks for sudo (it adds fuse3). Runs after the CLI so it keeps that `t3`.
    run omarchy-install-ai-t3-code stable --no-launch
  else
    run yay -S --needed --noconfirm t3code-bin
  fi
}

status_t3() {
  if have t3; then ok "t3"; else warn "t3 missing"; fi
  [[ $OS == arch ]] || return 0
  if [[ -x $T3_APPIMAGE ]] || pacman -Q t3code-bin >/dev/null 2>&1; then
    ok "T3 Code app"
  else
    warn "T3 Code app missing"
  fi
}
