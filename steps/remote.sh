# Tailscale, with Tailscale SSH, so the Herdr phone app can reach this machine. The T3 Code
# phone app connects through T3 Connect instead, which you turn on by hand (see install.sh).

step_remote() {
  os_remote
}

status_remote() {
  os_remote_status
}
