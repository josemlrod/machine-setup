# The T3 Code CLI. The desktop app comes from the OS packages (t3code-bin on Arch).

step_t3() {
  if have t3; then
    ok "t3"
  else
    run_installer "T3 Code CLI" https://t3.codes/install.sh sh
  fi
}

status_t3() {
  if have t3; then ok "t3"; else warn "t3 missing"; fi
}
