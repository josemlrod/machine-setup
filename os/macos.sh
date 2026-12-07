# macOS. Sourced by install.sh. Not filled in yet: the steps that use Homebrew
# formulas, installers and the links file already work here, but the Mac's own
# packages (casks, fonts, Rex) still need a list. See the README.
export BREW_PREFIX=/opt/homebrew

os_packages() {
  if xcode-select -p >/dev/null 2>&1; then
    ok "Xcode command line tools"
  else
    run xcode-select --install
  fi
  warn "macOS casks (Ghostty, T3 Code, Helium, fonts, Rex) are not listed yet; install them by hand"
}

os_packages_status() {
  if xcode-select -p >/dev/null 2>&1; then ok "Xcode command line tools"; else warn "Xcode command line tools missing"; fi
}

os_remote() {
  skip "remote access setup is Linux-only for now (turn on Remote Login in System Settings)"
}

os_remote_status() {
  skip "remote access status is Linux-only for now"
}
