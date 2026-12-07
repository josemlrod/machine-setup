# The Herdr desktop app. Its installer also sets up herdr-core (`hc`), and the
# app keeps both up to date after that.

herdr_installed() {
  have herdr-app || [[ -d $HOME/Applications/Herdr.app || -d /Applications/Herdr.app ]]
}

step_herdr() {
  if herdr_installed; then
    ok "herdr app"
  else
    run_installer Herdr https://releases.herdr.dev/app/install.sh sh
  fi
}

status_herdr() {
  if herdr_installed; then ok "herdr app"; else warn "herdr app missing"; fi
  if have hc; then ok "herdr-core (hc)"; else warn "herdr-core (hc) missing"; fi
}
