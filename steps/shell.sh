# zsh as the login shell, with oh-my-zsh.

step_shell() {
  needs zsh git || return "$NEEDS_RC"
  if [[ -d $HOME/.oh-my-zsh ]]; then
    ok "oh-my-zsh"
  else
    RUNZSH=no CHSH=no KEEP_ZSHRC=yes run_installer oh-my-zsh \
      https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh sh --unattended
  fi

  if [[ $(basename "$(login_shell)") == zsh ]]; then
    ok "login shell is zsh"
  else
    run chsh -s "$(command -v zsh)"
    info "log out and back in for the new shell to apply"
  fi
}

status_shell() {
  if [[ -d $HOME/.oh-my-zsh ]]; then ok "oh-my-zsh"; else warn "oh-my-zsh missing"; fi
  if [[ $(basename "$(login_shell)") == zsh ]]; then ok "login shell is zsh"; else warn "login shell is $(login_shell)"; fi
}
